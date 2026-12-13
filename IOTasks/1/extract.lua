local extensions = {
  lua = "lua",
  python = "py",
  haskell = "hs",
  ruby = "rb",
  javascript = "js",
  js = "js",
  bash = "sh",
  sh = "sh",
  c = "c",
  json = "json",
}

local function save(dir, number, language, lines)
  local extension = extensions[language] or "txt"
  local name = dir .. "/block_" .. number .. "." .. extension
  local file = assert(io.open(name, "w"))
  file:write(table.concat(lines, "\n"), "\n")
  file:close()
  return name
end

local function extract(input, dir)
  os.execute('mkdir -p "' .. dir .. '"')

  local created = {}
  local inside = false
  local language, lines, start = nil, nil, nil
  local line_number = 0

  for line in io.lines(input) do
    line_number = line_number + 1

    if not inside then
      local tag = line:match("^```(%S*)%s*$")
      if tag then
        inside = true
        language = tag:lower()
        lines = {}
        start = line_number
      end
    elseif line:match("^```%s*$") then
      inside = false
      table.insert(created, save(dir, #created + 1, language, lines))
    else
      table.insert(lines, line)
    end
  end

  return created, inside and start or nil
end

local input = arg[1]
local dir = arg[2] or "blocks"

if not input then
  print("Использование: lua extract.lua <файл.md> [папка]")
  os.exit(1)
end

local check = io.open(input, "r")
if not check then
  print("Не удалось открыть файл " .. input)
  os.exit(1)
end
check:close()

local created, unclosed = extract(input, dir)

print("Создано файлов: " .. #created)
for _, name in ipairs(created) do
  print("  " .. name)
end

if unclosed then
  print("Блок, начатый в строке " .. unclosed .. ", не закрыт и не сохранён")
end
