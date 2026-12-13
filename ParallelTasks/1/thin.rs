use std::env;
use std::fs;
use std::process;
use std::thread;

type Point = (f64, f64);

fn distance(a: Point, b: Point) -> f64 {
    ((a.0 - b.0).powi(2) + (a.1 - b.1).powi(2)).sqrt()
}

fn thin(route: &[Point], min_distance: f64) -> Vec<Point> {
    let mut kept: Vec<Point> = Vec::new();
    let last = route.len().saturating_sub(1);
    for (i, &point) in route.iter().enumerate() {
        let far_enough = match kept.last() {
            None => true,
            Some(&previous) => distance(previous, point) >= min_distance,
        };
        if far_enough || (i == last && i > 0) {
            kept.push(point);
        }
    }
    kept
}

fn parse_route(line: &str) -> Option<Vec<Point>> {
    let mut route = Vec::new();
    for pair in line.split_whitespace() {
        let (x, y) = pair.split_once(',')?;
        route.push((x.parse().ok()?, y.parse().ok()?));
    }
    Some(route)
}

fn format_route(route: &[Point]) -> String {
    route
        .iter()
        .map(|(x, y)| format!("({}, {})", x, y))
        .collect::<Vec<_>>()
        .join(" ")
}

fn main() {
    let args: Vec<String> = env::args().collect();
    if args.len() < 3 {
        println!("Использование: ./thin <файл маршрутов> <минимальное расстояние>");
        process::exit(1);
    }

    let text = fs::read_to_string(&args[1]).unwrap_or_else(|_| {
        println!("Не удалось открыть файл {}", args[1]);
        process::exit(1);
    });
    let min_distance: f64 = args[2].parse().unwrap_or_else(|_| {
        println!("Расстояние должно быть числом");
        process::exit(1);
    });

    let mut routes = Vec::new();
    for (number, line) in text.lines().enumerate() {
        if line.trim().is_empty() {
            continue;
        }
        match parse_route(line) {
            Some(route) => routes.push(route),
            None => println!("Некорректная строка {}: {}", number + 1, line),
        }
    }

    let parallel: Vec<Vec<Point>> = thread::scope(|scope| {
        let handles: Vec<_> = routes
            .iter()
            .enumerate()
            .map(|(i, route)| {
                scope.spawn(move || {
                    println!("Поток {:?} обрабатывает маршрут {}", thread::current().id(), i + 1);
                    thin(route, min_distance)
                })
            })
            .collect();
        handles.into_iter().map(|handle| handle.join().unwrap()).collect()
    });

    let sequential: Vec<Vec<Point>> = routes.iter().map(|route| thin(route, min_distance)).collect();

    println!();
    for (i, (route, result)) in routes.iter().zip(&parallel).enumerate() {
        println!("Маршрут {}: было {}, осталось {}", i + 1, route.len(), result.len());
        println!("  {}", format_route(result));
    }

    println!();
    if parallel == sequential {
        println!("Результат совпадает с последовательной обработкой");
    } else {
        println!("Результаты различаются!");
    }
}
