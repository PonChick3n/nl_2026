# Заметки по курсу

Привет на Lua:

```lua
print("Привет, мир!")
```

Факториал на Python:

```python
def factorial(n):
    return 1 if n == 0 else n * factorial(n - 1)

print(factorial(5))
```

Быстрая сортировка на Haskell:

```haskell
quicksort [] = []
quicksort (p:xs) = quicksort [x | x <- xs, x < p] ++ [p] ++ quicksort [x | x <- xs, x >= p]
```

Блок без указания языка:

```
просто текст
```

Этот блок забыли закрыть:

```ruby
puts "Привет"
