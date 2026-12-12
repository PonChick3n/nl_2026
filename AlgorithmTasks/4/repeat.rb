def longest_repeat(array)
  n = array.size
  common = Array.new(n + 1) { Array.new(n + 1, 0) }
  best = { length: 0, first: nil, second: nil }

  (1..n).each do |i|
    (i + 1..n).each do |j|
      next unless array[i - 1] == array[j - 1]

      common[i][j] = common[i - 1][j - 1] + 1
      length = [common[i][j], j - i].min

      if length > best[:length]
        best = { length: length, first: i - length, second: j - length }
      end
    end
  end

  best
end

def show(array)
  puts "Массив: #{array.inspect}"
  result = longest_repeat(array)

  if result[:length].zero?
    puts "Повторяющихся фрагментов нет"
  else
    fragment = array[result[:first], result[:length]]
    puts "Фрагмент: #{fragment.inspect}, длина #{result[:length]}"
    puts "Позиции: #{result[:first]} и #{result[:second]}"
  end
  puts
end

if ARGV.empty?
  show([1, 2, 3, 1, 2, 3, 1])
  show([3, 1, 4, 1, 5, 9, 2, 6, 1, 4, 1, 5])
  show([5, 5, 5, 5, 5])
  show([1, 2, 3, 4])
else
  show(ARGV.map(&:to_i))
end
