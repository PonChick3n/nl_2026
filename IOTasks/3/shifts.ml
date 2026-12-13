let night_ranges = [ (0, 360); (1320, 1800); (2520, 2880) ]

let overlap (a, b) (c, d) = max 0 (min b d - max a c)

let night_minutes start finish =
  List.fold_left (fun sum range -> sum + overlap (start, finish) range) 0 night_ranges

let parse_time text =
  try
    Scanf.sscanf text "%d:%d%!" (fun h m ->
      if h >= 0 && h < 24 && m >= 0 && m < 60 then Some (h * 60 + m) else None)
  with _ -> None

let valid_date text =
  try
    Scanf.sscanf text "%4d-%2d-%2d%!" (fun _ month day ->
      month >= 1 && month <= 12 && day >= 1 && day <= 31)
  with _ -> false

let parse_line line =
  match List.filter (fun word -> word <> "") (String.split_on_char ' ' line) with
  | [ name; date; start; finish ] when valid_date date -> (
      match (parse_time start, parse_time finish) with
      | Some s, Some f ->
          let f = if f <= s then f + 1440 else f in
          Some (name, f - s, night_minutes s f)
      | _ -> None)
  | _ -> None

let format_minutes m = Printf.sprintf "%d:%02d" (m / 60) (m mod 60)

let read_shifts path =
  let totals = Hashtbl.create 16 in
  let file = open_in path in
  let number = ref 0 in
  (try
     while true do
       let line = input_line file in
       incr number;
       if String.trim line <> "" then
         match parse_line line with
         | Some (name, total, night) ->
             let day_sum, night_sum =
               Option.value (Hashtbl.find_opt totals name) ~default:(0, 0)
             in
             Hashtbl.replace totals name (day_sum + total - night, night_sum + night)
         | None -> Printf.printf "Некорректная строка %d: %s\n" !number line
     done
   with End_of_file -> close_in file);
  totals

let () =
  if Array.length Sys.argv < 2 then (
    print_endline "Использование: ocaml shifts.ml <файл смен> [отчёт]";
    exit 1);
  let input = Sys.argv.(1) in
  let output = if Array.length Sys.argv > 2 then Sys.argv.(2) else "report.txt" in
  let totals =
    try read_shifts input
    with Sys_error _ ->
      print_endline ("Не удалось открыть файл " ^ input);
      exit 1
  in
  let rows = List.sort compare (Hashtbl.fold (fun k v acc -> (k, v) :: acc) totals []) in
  let report = open_out output in
  List.iter
    (fun (name, (day, night)) ->
      let line =
        Printf.sprintf "%s: день %s, ночь %s\n" name (format_minutes day) (format_minutes night)
      in
      print_string line;
      output_string report line)
    rows;
  close_out report;
  print_endline ("Отчёт сохранён в " ^ output)
