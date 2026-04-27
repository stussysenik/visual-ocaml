open Visual_ocaml

let render ({ Prototype_ladder.screen; diagnostics; summary } : Prototype_ladder.report)
    =
  let {
        Diagnostics.intent_count;
        fill_count;
        text_count;
        sdf_count;
        signature;
        _;
      } = diagnostics in
  Printf.printf "\027[2J\027[H";
  screen |> List.iter print_endline;
  print_endline "";
  Printf.printf "%s\n" summary;
  Printf.printf "intents=%d fills=%d text=%d sdf=%d\n" intent_count fill_count
    text_count sdf_count;
  Printf.printf "signature-prefix=%s\n%!"
    (String.sub signature 0 (min 120 (String.length signature)))

let rec loop store tick =
  render (Prototype_ladder.report store);
  print_string "> ";
  match read_line () with
  | exception End_of_file -> ()
  | line -> (
      match Prototype_ladder.parse_command line with
      | Error message ->
          print_endline message;
          loop store Int64.(add tick 1L)
      | Ok command -> (
          match Prototype_ladder.eval
                  ~now:(Time_ns.of_int64_exn tick)
                  store command
          with
          | Prototype_ladder.Stop -> ()
          | Continue (store, _report) -> loop store Int64.(add tick 1L)))

let () = loop (Prototype_ladder.create ()) 1L
