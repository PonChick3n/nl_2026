import std/[os, sets, strutils]

proc readUniqueLines(path: string): seq[string] =
  var seen = initHashSet[string]()
  for line in lines(path):
    let text = line.strip()
    if text.len > 0 and not seen.containsOrIncl(text):
      result.add(text)

proc main() =
  if paramCount() < 2:
    echo "Использование: ./compare <файл1> <файл2> [отчёт]"
    quit(1)

  let firstPath = paramStr(1)
  let secondPath = paramStr(2)
  let reportPath = if paramCount() >= 3: paramStr(3) else: "report.txt"

  for path in [firstPath, secondPath]:
    if not fileExists(path):
      echo "Не удалось открыть файл ", path
      quit(1)

  let first = readUniqueLines(firstPath)
  let second = readUniqueLines(secondPath)
  let firstSet = first.toHashSet()
  let secondSet = second.toHashSet()

  var onlyFirst, onlySecond, both = 0

  for line in first:
    if line in secondSet:
      echo "= ", line
      inc both
    else:
      echo "- ", line
      inc onlyFirst

  for line in second:
    if line notin firstSet:
      echo "+ ", line
      inc onlySecond

  let report = "Только в " & firstPath & ": " & $onlyFirst & "\n" &
               "Только в " & secondPath & ": " & $onlySecond & "\n" &
               "В обоих файлах: " & $both & "\n"
  writeFile(reportPath, report)

  echo ""
  stdout.write(report)
  echo "Отчёт сохранён в ", reportPath

main()
