open Alcotest
open Visual_ocaml

let script =
  [
    (10L, Prototype_ladder.Move_selection 1);
    (20L, Prototype_ladder.Nudge_mid 15);
    (30L, Prototype_ladder.Zoom_by 1);
    (40L, Prototype_ladder.Cycle_render_mode);
  ]

let test_replay_is_deterministic () =
  let left =
    Prototype_ladder.replay_script script
    |> List.map (fun (snapshot : Prototype_ladder.snapshot) -> snapshot.signature)
  in
  let right =
    Prototype_ladder.replay_script script
    |> List.map (fun (snapshot : Prototype_ladder.snapshot) -> snapshot.signature)
  in
  check (list string) "same script yields same signatures" left right

let test_render_mode_cycle_changes_signature () =
  let store = Prototype_ladder.create () in
  let before = Store.signature ~width:960 ~height:640 store in
  let store, _ =
    Store.dispatch store
      (Event.create ~at:(Time_ns.of_int64_exn 1L) Prototype_ladder.Cycle_render_mode)
  in
  let after = Store.signature ~width:960 ~height:640 store in
  check bool "mode cycle should affect the rendered frame" true (before <> after)

let test_selection_is_clamped () =
  let store = Prototype_ladder.create () in
  let store, _ =
    Store.dispatch store
      (Event.create ~at:(Time_ns.of_int64_exn 1L)
         (Prototype_ladder.Move_selection 99))
  in
  check int "selection stays inside the visible ladder" 4
    (Store.model store).selected_offset

let test_ascii_view_marks_selection () =
  let lines = Prototype_ladder.ascii_lines Prototype_ladder.initial_model in
  check bool "one visible row is selected" true
    (List.exists
       (fun line -> String.length line > 0 && String.get line 0 = '>')
       lines)

let test_frame_diagnostics_are_consistent () =
  let store = Prototype_ladder.create () in
  let frame = Store.frame ~width:960 ~height:640 store in
  let diagnostics = Diagnostics.of_frame frame in
  check int "intent count matches category totals" diagnostics.intent_count
    (diagnostics.fill_count + diagnostics.text_count + diagnostics.sdf_count)

let test_parse_command_supports_text_protocol () =
  let parsed = Prototype_ladder.parse_command "mid 15" in
  check string "mid command parses"
    "nudge-mid(15)"
    (match parsed with
    | Ok (Prototype_ladder.Step action) -> Prototype_ladder.string_of_action action
    | _ -> "bad")

let test_help_command_keeps_session_alive () =
  let store = Prototype_ladder.create () in
  match
    Prototype_ladder.eval ~now:(Time_ns.of_int64_exn 1L) store Prototype_ladder.Help
  with
  | Prototype_ladder.Stop -> fail "help should not stop the session"
  | Continue (_store, report) ->
      check bool "help prepends command documentation" true
        (match report.screen with
        | "commands:" :: _ -> true
        | _ -> false)

let test_reset_command_resets_model () =
  let store = Prototype_ladder.create () in
  let store, _ =
    Store.dispatch store
      (Event.create ~at:(Time_ns.of_int64_exn 1L) (Prototype_ladder.Nudge_mid 25))
  in
  match
    Prototype_ladder.eval ~now:(Time_ns.of_int64_exn 2L) store Prototype_ladder.Reset
  with
  | Prototype_ladder.Stop -> fail "reset should not stop the session"
  | Continue (store, _report) ->
      check int "reset returns to initial mid" Prototype_ladder.initial_model.mid_price
        (Store.model store).mid_price

let test_report_is_rendered_from_workstation_shell () =
  let report = Prototype_ladder.report (Prototype_ladder.create ()) in
  check bool "report includes inspector panel text" true
    (List.exists
       (fun line -> String.length line > 0 && String.contains line 'I')
       report.screen);
  check bool "rendered screen exposes staged diagnostics" true
    (List.exists
       (fun line ->
         String.length line > 0
         && String.contains line 'l'
         && String.contains line 'r'
         && String.contains line '=')
       report.screen)

let () =
  run "prototype_ladder"
    [
      ( "prototype",
        [
          test_case "replay is deterministic" `Quick
            test_replay_is_deterministic;
          test_case "render mode cycle changes signature" `Quick
            test_render_mode_cycle_changes_signature;
          test_case "selection is clamped" `Quick test_selection_is_clamped;
          test_case "ascii view marks selection" `Quick
            test_ascii_view_marks_selection;
          test_case "frame diagnostics are consistent" `Quick
            test_frame_diagnostics_are_consistent;
          test_case "parse command supports text protocol" `Quick
            test_parse_command_supports_text_protocol;
          test_case "help command keeps session alive" `Quick
            test_help_command_keeps_session_alive;
          test_case "reset command resets model" `Quick
            test_reset_command_resets_model;
          test_case "report is rendered from workstation shell" `Quick
            test_report_is_rendered_from_workstation_shell;
        ] );
    ]
