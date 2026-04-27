open Alcotest
open Visual_ocaml

let contains_substring text needle =
  let text_length = String.length text in
  let needle_length = String.length needle in
  let rec loop index =
    if index + needle_length > text_length then false
    else if String.sub text index needle_length = needle then true
    else loop (index + 1)
  in
  if needle_length = 0 then true else loop 0

let substring_index text needle =
  let text_length = String.length text in
  let needle_length = String.length needle in
  let rec loop index =
    if index + needle_length > text_length then None
    else if String.sub text index needle_length = needle then Some index
    else loop (index + 1)
  in
  if needle_length = 0 then Some 0 else loop 0

let find_surface id surfaces =
  List.find_opt (fun (surface : Prototype_ladder.surface_snapshot) -> surface.id = id)
    surfaces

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

let test_report_includes_multi_surface_workstation_panels () =
  let report = Prototype_ladder.report (Prototype_ladder.create ()) in
  let screen =
    report.screen |> String.concat "\n"
  in
  check bool "report renders market summary panel" true
    (contains_substring screen "Market Summary");
  check bool "report renders recent actions panel" true
    (contains_substring screen "Recent Actions")

let test_recent_actions_are_bounded_and_newest_first () =
  let store = Prototype_ladder.create () in
  let apply at action store =
    Store.dispatch store (Event.create ~at:(Time_ns.of_int64_exn at) action) |> fst
  in
  let store =
    store
    |> apply 10L (Prototype_ladder.Nudge_mid 1)
    |> apply 20L (Prototype_ladder.Move_selection 1)
    |> apply 30L (Prototype_ladder.Zoom_by 1)
    |> apply 40L (Prototype_ladder.Nudge_mid 2)
    |> apply 50L (Prototype_ladder.Move_selection 2)
    |> apply 60L Prototype_ladder.Cycle_render_mode
  in
  let screen = Prototype_ladder.report store |> fun report -> String.concat "\n" report.screen in
  check bool "oldest action is trimmed from bounded history" false
    (contains_substring screen "t=10 mid+1");
  check bool "newest action is rendered" true
    (contains_substring screen "t=60 mode");
  match (substring_index screen "t=60 mode", substring_index screen "t=50 sel+2")
  with
  | Some newest, Some older ->
      check bool "newest action appears before older history entries" true
        (newest < older)
  | _ -> fail "expected rendered recent actions"

let test_session_exposes_named_surface_snapshots () =
  let session = Prototype_ladder.session (Prototype_ladder.create ()) in
  check (list string) "session exposes named workstation surfaces"
    [ "ladder"; "market-summary"; "inspector"; "recent-actions" ]
    (List.map
       (fun (surface : Prototype_ladder.surface_snapshot) -> surface.id)
       session.surfaces);
  check bool "recent actions surface keeps boot entry" true
    (match find_surface "recent-actions" session.surfaces with
    | Some surface -> List.exists (( = ) "t=0 boot") surface.lines
    | None -> false);
  check bool "session screen still renders market summary panel" true
    (contains_substring (String.concat "\n" session.screen) "Market Summary")

let test_replay_snapshots_carry_shared_session_contract () =
  let snapshots = Prototype_ladder.replay_script script in
  match List.rev snapshots with
  | latest :: _ ->
      check bool "replay snapshot carries recent actions surface data" true
        (match find_surface "recent-actions" latest.session.surfaces with
        | Some surface -> List.length surface.lines > 0
        | None -> false);
      check bool "replay snapshot exposes replay context metadata" true
        (match latest.session.context with
        | Prototype_ladder.Replay { step; at; action } ->
            step = latest.step && at = latest.at && action = latest.action
        | _ -> false)
  | [] -> fail "expected replay snapshots"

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
          test_case "report includes multi-surface workstation panels" `Quick
            test_report_includes_multi_surface_workstation_panels;
          test_case "recent actions are bounded and newest first" `Quick
            test_recent_actions_are_bounded_and_newest_first;
          test_case "session exposes named surface snapshots" `Quick
            test_session_exposes_named_surface_snapshots;
          test_case "replay snapshots carry shared session contract" `Quick
            test_replay_snapshots_carry_shared_session_contract;
        ] );
    ]
