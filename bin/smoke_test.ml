open Visual_ocaml

let script =
  [
    (10L, Prototype_ladder.Move_selection 1);
    (20L, Prototype_ladder.Nudge_mid 10);
    (30L, Prototype_ladder.Zoom_by 1);
    (40L, Prototype_ladder.Cycle_render_mode);
    (50L, Prototype_ladder.Move_selection (-2));
  ]

let print_report step action effects store =
  let report = Prototype_ladder.report store in
  let diagnostics = report.diagnostics in
  Printf.printf "step=%d action=%s effects=%d\n" step action effects;
  report.screen |> List.iter print_endline;
  Printf.printf "%s\n" report.summary;
  Printf.printf "intents=%d layout=%d render=%d batches=%d lines=%d\n"
    diagnostics.intent_count diagnostics.layout_box_count
    diagnostics.render_command_count diagnostics.batch_count
    diagnostics.rendered_line_count;
  Printf.printf "signature=%s\n\n" diagnostics.signature

let () =
  let store = Prototype_ladder.create () in
  print_report 0 "initial" 0 store;
  ignore
    (List.fold_left
       (fun store (step, (timestamp, action)) ->
         let store, effects =
           Store.dispatch store
             (Event.create ~at:(Time_ns.of_int64_exn timestamp) action)
         in
         print_report (step + 1) (Prototype_ladder.string_of_action action)
           (List.length effects) store;
         store)
       store (List.mapi (fun index event -> (index, event)) script))
