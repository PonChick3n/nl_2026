struct TridiagonalSystem
    a::Vector{Float64}
    b::Vector{Float64}
    c::Vector{Float64}
    d::Vector{Float64}
end

function solve(s::TridiagonalSystem)
    n = length(s.b)
    p = zeros(n)
    q = zeros(n)
    for i in 1:n
        lower = i > 1 ? s.a[i-1] : 0.0
        m = s.b[i] - lower * (i > 1 ? p[i-1] : 0.0)
        abs(m) < 1e-12 && return nothing
        p[i] = i < n ? s.c[i] / m : 0.0
        q[i] = (s.d[i] - lower * (i > 1 ? q[i-1] : 0.0)) / m
    end
    x = zeros(n)
    x[n] = q[n]
    for i in n-1:-1:1
        x[i] = q[i] - p[i] * x[i+1]
    end
    return x
end

function residual(s::TridiagonalSystem, x::Vector{Float64})
    n = length(x)
    worst = 0.0
    for i in 1:n
        value = s.b[i] * x[i]
        i > 1 && (value += s.a[i-1] * x[i-1])
        i < n && (value += s.c[i] * x[i+1])
        worst = max(worst, abs(value - s.d[i]))
    end
    return worst
end

function read_systems(path)
    systems = TridiagonalSystem[]
    numbers = Int[]
    blocks = split(strip(read(path, String)), r"\n\s*\n")
    for (k, block) in enumerate(blocks)
        rows = [parse.(Float64, split(line)) for line in split(strip(block), '\n')]
        if length(rows) == 4 && length(rows[1]) == length(rows[3]) == length(rows[2]) - 1 == length(rows[4]) - 1
            push!(systems, TridiagonalSystem(rows...))
            push!(numbers, k)
        else
            println("Система $k записана неверно и пропущена")
        end
    end
    return systems, numbers
end

if length(ARGS) < 1
    println("Использование: julia -t 4 tridiag.jl <файл систем>")
    exit(1)
end
if !isfile(ARGS[1])
    println("Не удалось открыть файл $(ARGS[1])")
    exit(1)
end

systems, numbers = read_systems(ARGS[1])
println("Систем: $(length(systems)), потоков: $(Threads.nthreads())")

parallel = Vector{Any}(undef, length(systems))
Threads.@threads for i in eachindex(systems)
    println("Поток $(Threads.threadid()) решает систему $(numbers[i])")
    parallel[i] = solve(systems[i])
end

sequential = [solve(s) for s in systems]

println()
for (i, x) in enumerate(parallel)
    if x === nothing
        println("Система $(numbers[i]): метод прогонки неприменим (нулевой знаменатель)")
    else
        println("Система $(numbers[i]): x = $(round.(x, digits=4))")
        println("  невязка = $(residual(systems[i], x))")
    end
end

println()
println(isequal(parallel, sequential) ? "Результаты совпадают с последовательным расчётом" : "Результаты различаются!")
