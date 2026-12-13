import java.io.File
import kotlin.concurrent.thread
import kotlin.math.pow
import kotlin.math.roundToInt
import kotlin.system.exitProcess
import kotlin.system.measureNanoTime

class Image(val width: Int, val height: Int, val pixels: ByteArray)

fun readPpm(path: String): Image {
    val bytes = File(path).readBytes()
    var pos = 0

    fun isSpace(i: Int) = bytes[i].toInt().toChar().isWhitespace()

    fun nextToken(): String {
        while (pos < bytes.size && (isSpace(pos) || bytes[pos] == '#'.code.toByte())) {
            if (bytes[pos] == '#'.code.toByte()) {
                while (pos < bytes.size && bytes[pos] != '\n'.code.toByte()) pos++
            } else {
                pos++
            }
        }
        val start = pos
        while (pos < bytes.size && !isSpace(pos)) pos++
        return String(bytes, start, pos - start)
    }

    require(nextToken() == "P6") { "Поддерживается только формат PPM P6" }
    val width = nextToken().toInt()
    val height = nextToken().toInt()
    require(nextToken() == "255") { "Поддерживается только глубина 255" }
    pos++

    val size = width * height * 3
    require(bytes.size - pos >= size) { "Файл обрезан" }
    return Image(width, height, bytes.copyOfRange(pos, pos + size))
}

fun writePpm(path: String, image: Image) {
    File(path).outputStream().use {
        it.write("P6\n${image.width} ${image.height}\n255\n".toByteArray())
        it.write(image.pixels)
    }
}

fun gammaTable(gamma: Double) =
    ByteArray(256) { (255.0 * (it / 255.0).pow(gamma)).roundToInt().toByte() }

fun correctRows(image: Image, result: ByteArray, table: ByteArray, fromRow: Int, toRow: Int) {
    for (i in fromRow * image.width * 3 until toRow * image.width * 3) {
        result[i] = table[image.pixels[i].toInt() and 0xFF]
    }
}

fun correctParallel(image: Image, table: ByteArray, threads: Int): ByteArray {
    val result = ByteArray(image.pixels.size)
    val rowsPerThread = (image.height + threads - 1) / threads
    val workers = (0 until threads).mapNotNull { k ->
        val from = k * rowsPerThread
        val to = minOf(image.height, from + rowsPerThread)
        if (from >= to) null
        else thread {
            println("${Thread.currentThread().name}: строки $from–${to - 1}")
            correctRows(image, result, table, from, to)
        }
    }
    workers.forEach { it.join() }
    return result
}

fun correctSequential(image: Image, table: ByteArray): ByteArray {
    val result = ByteArray(image.pixels.size)
    correctRows(image, result, table, 0, image.height)
    return result
}

fun main(args: Array<String>) {
    if (args.size < 3) {
        println("Использование: kotlinr gamma.jar <вход.ppm> <выход.ppm> <гамма> [потоки]")
        exitProcess(1)
    }
    val gamma = args[2].toDoubleOrNull()
    val threads = args.getOrNull(3)?.toIntOrNull() ?: 4
    if (gamma == null || gamma <= 0 || threads <= 0) {
        println("Гамма и число потоков должны быть положительными числами")
        exitProcess(1)
    }

    val image = try {
        readPpm(args[0])
    } catch (e: Exception) {
        println("Не удалось прочитать ${args[0]}: ${e.message}")
        exitProcess(1)
    }
    println("Изображение ${image.width}x${image.height}, гамма $gamma, потоков $threads")

    val table = gammaTable(gamma)
    lateinit var parallel: ByteArray
    lateinit var sequential: ByteArray
    val sequentialTime = measureNanoTime { sequential = correctSequential(image, table) }
    val parallelTime = measureNanoTime { parallel = correctParallel(image, table, threads) }

    println("Последовательно: ${sequentialTime / 1_000_000.0} мс")
    println("Параллельно: ${parallelTime / 1_000_000.0} мс")
    println(
        if (parallel.contentEquals(sequential)) "Результаты совпадают"
        else "Результаты различаются!"
    )

    writePpm(args[1], Image(image.width, image.height, parallel))
    println("Результат сохранён в ${args[1]}")
}
