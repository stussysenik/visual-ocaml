open Alcotest
open Visual_ocaml

let sample_frame () =
  frame
    ~width:1440
    ~height:900
    (panel
       ~id:"root"
       ~surface:Surface.Canvas
       ~layout:(Layout.column ~gap:16. ~padding:(Insets.uniform 24.) ())
       [ panel
           ~surface:Surface.Panel
           ~layout:(Layout.row ~gap:8. ())
           [ label ~tone:Surface.Ink ~style:Typography.mono "ESM6";
             shape ~fill:Surface.Positive
               (Sdf.rect ~width:240. ~height:18. ~radius:4.) ];
         label ~tone:Surface.Muted ~style:Typography.caption
           "deterministic depth view" ])

let test_signature_is_deterministic () =
  let left = signature (sample_frame ()) in
  let right = signature (sample_frame ()) in
  check string "same model yields same frame signature" left right

let test_intent_order_is_stable () =
  let tags =
    intents (sample_frame ())
    |> List.map (function
         | Fill_surface _ -> "fill"
         | Draw_text _ -> "text"
         | Draw_sdf _ -> "sdf")
  in
  check
    (list string)
    "panels render before their descendants"
    [ "fill"; "fill"; "text"; "sdf"; "text" ]
    tags

let test_theme_tokens_are_resolved_semantically () =
  let accent = Theme.resolve_surface Surface.Accent |> Color.to_hex_rgba in
  check string "accent color is stable" "#57A0FFFF" accent

let test_frame_rejects_non_positive_dimensions () =
  check_raises "negative sizes are invalid"
    (Invalid_argument "frame expects positive width and height")
    (fun () -> ignore (frame ~width:0 ~height:600 empty))

let test_pipeline_stages_are_deterministic () =
  let frame = sample_frame () in
  let left_layout = Pipeline.layout frame in
  let right_layout = Pipeline.layout frame in
  let left_ir = Pipeline.render_ir frame in
  let right_ir = Pipeline.render_ir frame in
  let left_batches = Pipeline.batch_plan frame in
  let right_batches = Pipeline.batch_plan frame in
  check int "layout box count is stable" (List.length left_layout)
    (List.length right_layout);
  check int "render command count is stable" (List.length left_ir)
    (List.length right_ir);
  check int "batch count is stable" (List.length left_batches)
    (List.length right_batches)

let test_reference_renderer_outputs_textual_surface () =
  let lines = Reference_cpu.render (sample_frame ()) in
  check bool "reference render includes scene labels" true
    (List.exists
       (fun line -> String.length line > 0 && String.contains line 'E')
       lines)

let test_diagnostics_include_pipeline_counts () =
  let diagnostics = Diagnostics.of_frame (sample_frame ()) in
  check bool "layout box count is tracked" true
    (diagnostics.layout_box_count > 0);
  check bool "render command count is tracked" true
    (diagnostics.render_command_count > 0);
  check bool "batch count is tracked" true (diagnostics.batch_count > 0);
  check bool "rendered line count is tracked" true
    (diagnostics.rendered_line_count > 0)

module Counter = struct
  type model = {
    count : int;
    last_updated_at : int64;
  }

  type action =
    | Add of int
    | Clamp_non_negative

  let view { count; last_updated_at } =
    panel
      ~surface:Surface.Canvas
      ~layout:(Layout.column ~padding:(Insets.uniform 8.) ())
      [ label ~tone:Surface.Ink ~style:Typography.mono
          (Printf.sprintf "count:%d@%Ld" count last_updated_at) ]

  let update ({ Event.at; action } : action Event.t) ({ count; _ } : model) =
    let last_updated_at = Time_ns.to_int64 at in
    match action with
    | Add delta ->
        let count = count + delta in
        let model = { count; last_updated_at } in
        if count < 0 then
          Store.with_effects model [ Effect.emit Clamp_non_negative ]
        else Store.no_effects model
    | Clamp_non_negative ->
        Store.no_effects { count = max 0 count; last_updated_at }

  let spec = { Store.update; view }
end

let test_store_dispatch_is_explicit () =
  let store =
    Store.create
      ~initial:{ Counter.count = 1; last_updated_at = 0L }
      ~spec:Counter.spec
  in
  let store, effects =
    Store.dispatch store
      (Event.create ~at:(Time_ns.of_int64_exn 12L) (Counter.Add (-3)))
  in
  check int "dispatch updates model immediately" (-2) (Store.model store).count;
  check int64 "timestamp is stored explicitly" 12L
    (Store.model store).last_updated_at;
  check (list string) "follow-up effects are returned as data"
    [ "clamp" ]
    (List.map
       (function
         | Effect.Emit Counter.Clamp_non_negative -> "clamp"
         | Ignore -> "ignore"
         | Batch _ -> "batch"
         | Emit (Counter.Add _) -> "add")
       effects)

let test_store_signature_is_deterministic () =
  let make_store count =
    Store.create
      ~initial:{ Counter.count = count; last_updated_at = 99L }
      ~spec:Counter.spec
  in
  let left = Store.signature ~width:300 ~height:120 (make_store 7) in
  let right = Store.signature ~width:300 ~height:120 (make_store 7) in
  check string "same store state yields same frame signature" left right

let test_store_effects_do_not_run_implicitly () =
  let store =
    Store.create
      ~initial:{ Counter.count = 0; last_updated_at = 0L }
      ~spec:Counter.spec
  in
  let store, _effects =
    Store.dispatch store
      (Event.create ~at:(Time_ns.of_int64_exn 5L) (Counter.Add (-1)))
  in
  check int "negative model persists until caller handles effects" (-1)
    (Store.model store).count

let () =
  run "visual_ocaml"
    [ ( "core",
        [ test_case "signature is deterministic" `Quick
            test_signature_is_deterministic;
          test_case "intent order is stable" `Quick test_intent_order_is_stable;
          test_case "theme tokens are semantic" `Quick
            test_theme_tokens_are_resolved_semantically;
          test_case "frame validates dimensions" `Quick
            test_frame_rejects_non_positive_dimensions;
          test_case "pipeline stages are deterministic" `Quick
            test_pipeline_stages_are_deterministic;
          test_case "reference renderer outputs textual surface" `Quick
            test_reference_renderer_outputs_textual_surface;
          test_case "diagnostics include pipeline counts" `Quick
            test_diagnostics_include_pipeline_counts ] );
      ( "store",
        [ test_case "dispatch is explicit" `Quick test_store_dispatch_is_explicit;
          test_case "store signature is deterministic" `Quick
            test_store_signature_is_deterministic;
          test_case "effects do not run implicitly" `Quick
            test_store_effects_do_not_run_implicitly ] ) ]
