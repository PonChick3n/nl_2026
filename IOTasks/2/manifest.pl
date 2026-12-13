use strict;
use warnings;
use utf8;
use open qw(:std :encoding(UTF-8));

sub read_manifest {
    my ($path) = @_;
    my %versions;
    open(my $file, '<', $path) or die "Не удалось открыть файл $path\n";
    while (my $line = <$file>) {
        chomp $line;
        next if $line =~ /^\s*$/;
        if ($line =~ /^\s*(\S+)\s+(\d+(?:\.\d+)*)\s*$/) {
            $versions{$1} = $2;
        } else {
            print "Пропущена строка $. в $path: $line\n";
        }
    }
    close($file);
    return %versions;
}

sub compare_versions {
    my ($first, $second) = @_;
    my @x = split /\./, $first;
    my @y = split /\./, $second;
    my $length = @x > @y ? scalar @x : scalar @y;
    for my $i (0 .. $length - 1) {
        my $left = $x[$i] // 0;
        my $right = $y[$i] // 0;
        return $left <=> $right if $left != $right;
    }
    return 0;
}

my ($old_path, $new_path, $report_path) = @ARGV;
die "Использование: perl manifest.pl <старый> <новый> [отчёт]\n" unless $new_path;
$report_path //= 'report.txt';

my %old = read_manifest($old_path);
my %new = read_manifest($new_path);
my (@updated, @downgraded, @added, @removed);

for my $name (sort keys %new) {
    if (!exists $old{$name}) {
        push @added, "$name $new{$name}";
    } else {
        my $order = compare_versions($old{$name}, $new{$name});
        push @updated, "$name $old{$name} -> $new{$name}" if $order < 0;
        push @downgraded, "$name $old{$name} -> $new{$name}" if $order > 0;
    }
}
for my $name (sort keys %old) {
    push @removed, "$name $old{$name}" unless exists $new{$name};
}

my @groups = (
    ['Обновлены', \@updated],
    ['Откатились', \@downgraded],
    ['Появились', \@added],
    ['Исчезли', \@removed],
);

open(my $report, '>', $report_path) or die "Не удалось создать файл $report_path\n";
for my $group (@groups) {
    my ($title, $items) = @$group;
    my $text = "$title (" . scalar(@$items) . "):\n";
    $text .= "  $_\n" for @$items;
    print $text;
    print $report $text;
}
close($report);
print "Отчёт сохранён в $report_path\n";
