import core.thread : Thread;
import std.file : exists, read;
import std.parallelism : parallel;
import std.path : baseName;
import std.stdio : writefln, writeln;

struct Result
{
    long offset = -1;
    ubyte value;
    string reason;
}

string secondByteReason(ubyte lead, ubyte c)
{
    if (c < 0x80 || c > 0xBF)
        return "ожидался продолжающий байт";
    if (lead == 0xE0 || lead == 0xF0)
        return "избыточно длинная запись";
    if (lead == 0xED)
        return "суррогатный код";
    return "код больше U+10FFFF";
}

Result check(const ubyte[] data)
{
    size_t i = 0;
    while (i < data.length)
    {
        ubyte b = data[i];
        if (b < 0x80)
        {
            i++;
            continue;
        }

        int need;
        ubyte low = 0x80, high = 0xBF;
        if (b >= 0xC2 && b <= 0xDF)
            need = 1;
        else if (b >= 0xE0 && b <= 0xEF)
        {
            need = 2;
            if (b == 0xE0) low = 0xA0;
            if (b == 0xED) high = 0x9F;
        }
        else if (b >= 0xF0 && b <= 0xF4)
        {
            need = 3;
            if (b == 0xF0) low = 0x90;
            if (b == 0xF4) high = 0x8F;
        }
        else if (b < 0xC0)
            return Result(i, b, "продолжающий байт без ведущего");
        else if (b < 0xC2)
            return Result(i, b, "избыточно длинная запись");
        else
            return Result(i, b, "недопустимый байт");

        foreach (k; 1 .. need + 1)
        {
            if (i + k >= data.length)
                return Result(i, b, "последовательность обрезана в конце файла");
            ubyte c = data[i + k];
            if (k == 1 && (c < low || c > high))
                return Result(i + k, c, secondByteReason(b, c));
            if (k > 1 && (c < 0x80 || c > 0xBF))
                return Result(i + k, c, "ожидался продолжающий байт");
        }
        i += need + 1;
    }
    return Result();
}

void main(string[] args)
{
    auto paths = args[1 .. $];
    if (paths.length == 0)
    {
        writeln("Использование: ./utf8check <файл1> <файл2> ...");
        return;
    }

    auto parallelResults = new Result[paths.length];
    foreach (i, path; parallel(paths, 1))
    {
        writefln("Поток %s проверяет %s", Thread.getThis().id, baseName(path));
        if (exists(path))
            parallelResults[i] = check(cast(ubyte[]) read(path));
        else
            parallelResults[i] = Result(-2);
    }

    auto sequentialResults = new Result[paths.length];
    foreach (i, path; paths)
        if (exists(path))
            sequentialResults[i] = check(cast(ubyte[]) read(path));
        else
            sequentialResults[i] = Result(-2);

    writeln();
    foreach (i, path; paths)
    {
        auto r = parallelResults[i];
        if (r.offset == -2)
            writefln("%s: файл не найден", baseName(path));
        else if (r.offset == -1)
            writefln("%s: корректен", baseName(path));
        else
            writefln("%s: ошибка в байте %d (0x%02X): %s", baseName(path), r.offset, r.value, r.reason);
    }

    writeln();
    writeln(parallelResults == sequentialResults
            ? "Результаты совпадают с последовательной проверкой"
            : "Результаты различаются!");
}
