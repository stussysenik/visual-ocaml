module Length = struct
  type t =
    | Px of float
    | Fill
    | Hug

  let px value =
    if value < 0. then invalid_arg "Length.px expects a non-negative value";
    Px value
end

module Insets = struct
  type t = {
    top : float;
    right : float;
    bottom : float;
    left : float;
  }

  let uniform value =
    if value < 0. then invalid_arg "Insets.uniform expects a non-negative value";
    { top = value; right = value; bottom = value; left = value }
end

module Surface = struct
  type t =
    | Canvas
    | Panel
    | Panel_alt
    | Ink
    | Muted
    | Accent
    | Positive
    | Negative
end

module Color = struct
  type t = {
    red : int;
    green : int;
    blue : int;
    alpha : int;
  }

  let to_hex_rgba color =
    Printf.sprintf "#%02X%02X%02X%02X" color.red color.green color.blue color.alpha
end

module Time_ns = struct
  type t = int64

  let zero = 0L

  let of_int64_exn value =
    if Int64.compare value 0L < 0 then
      invalid_arg "Time_ns.of_int64_exn expects a non-negative value";
    value

  let to_int64 value = value
  let add t delta = of_int64_exn Int64.(add t delta)
  let compare = Int64.compare
end

module Event = struct
  type 'action t = {
    at : Time_ns.t;
    action : 'action;
  }

  let create ~at action = { at; action }
end

module Effect = struct
  type 'action t =
    | Ignore
    | Emit of 'action
    | Batch of 'action t list

  let none = Ignore
  let emit action = Emit action
  let batch effects = Batch effects
end

module Typography = struct
  type scale =
    | Display
    | Title
    | Body
    | Caption
    | Mono

  type weight =
    | Regular
    | Medium
    | Semibold

  type t = {
    scale : scale;
    weight : weight;
  }

  let display = { scale = Display; weight = Semibold }
  let title = { scale = Title; weight = Semibold }
  let body = { scale = Body; weight = Regular }
  let caption = { scale = Caption; weight = Medium }
  let mono = { scale = Mono; weight = Medium }
end

module Theme = struct
  let resolve_surface = function
    | Surface.Canvas -> { Color.red = 11; green = 15; blue = 18; alpha = 255 }
    | Panel -> { Color.red = 20; green = 26; blue = 31; alpha = 255 }
    | Panel_alt -> { Color.red = 30; green = 38; blue = 46; alpha = 255 }
    | Ink -> { Color.red = 230; green = 236; blue = 240; alpha = 255 }
    | Muted -> { Color.red = 127; green = 139; blue = 150; alpha = 255 }
    | Accent -> { Color.red = 87; green = 160; blue = 255; alpha = 255 }
    | Positive -> { Color.red = 49; green = 187; blue = 120; alpha = 255 }
    | Negative -> { Color.red = 228; green = 87; blue = 93; alpha = 255 }
end

module Layout = struct
  type axis =
    | Row
    | Column

  type align =
    | Start
    | Center
    | End
    | Stretch

  type t = {
    axis : axis;
    gap : float;
    padding : Insets.t;
    width : Length.t;
    height : Length.t;
    align : align;
  }

  let make axis ?(gap = 0.) ?(padding = Insets.uniform 0.) ?(width = Length.Hug)
      ?(height = Length.Hug) ?(align = Start) () =
    if gap < 0. then invalid_arg "Layout gap must be non-negative";
    { axis; gap; padding; width; height; align }

  let row = make Row
  let column = make Column
end

module Sdf = struct
  type primitive =
    | Rect of {
        width : float;
        height : float;
        radius : float;
      }
    | Circle of { radius : float }
    | Line of {
        x1 : float;
        y1 : float;
        x2 : float;
        y2 : float;
        thickness : float;
      }

  let ensure_non_negative label value =
    if value < 0. then invalid_arg (label ^ " expects a non-negative value")

  let rect ~width ~height ~radius =
    ensure_non_negative "Sdf.rect width" width;
    ensure_non_negative "Sdf.rect height" height;
    ensure_non_negative "Sdf.rect radius" radius;
    Rect { width; height; radius }

  let circle ~radius =
    ensure_non_negative "Sdf.circle radius" radius;
    Circle { radius }

  let line ~x1 ~y1 ~x2 ~y2 ~thickness =
    let (_ : float * float * float * float) = (x1, y1, x2, y2) in
    ensure_non_negative "Sdf.line thickness" thickness;
    Line { x1; y1; x2; y2; thickness }
end

type label = {
  content : string;
  tone : Surface.t;
  style : Typography.t;
}

type shape = {
  primitive : Sdf.primitive;
  fill : Surface.t;
  stroke : Surface.t option;
}

type node =
  | Empty
  | Label of label
  | Shape of shape
  | Panel of {
      id : string option;
      surface : Surface.t;
      border : Surface.t option;
      layout : Layout.t;
      children : node list;
    }
  | Stack of {
      layout : Layout.t;
      children : node list;
    }

type frame = {
  width : int;
  height : int;
  root : node;
}

type intent =
  | Fill_surface of Surface.t
  | Draw_text of {
      content : string;
      style : Typography.t;
      tone : Surface.t;
    }
  | Draw_sdf of {
      primitive : Sdf.primitive;
      fill : Surface.t;
      stroke : Surface.t option;
    }

let empty = Empty

let label ~tone ~style content = Label { content; tone; style }

let shape ?stroke ~fill primitive = Shape { primitive; fill; stroke }

let panel ?id ?border ~surface ~layout children =
  Panel { id; surface; border; layout; children }

let stack ~layout children = Stack { layout; children }

let frame ~width ~height root =
  if width <= 0 || height <= 0 then
    invalid_arg "frame expects positive width and height";
  { width; height; root }

let rec intents_of_node = function
  | Empty -> []
  | Label { content; tone; style } -> [ Draw_text { content; tone; style } ]
  | Shape { primitive; fill; stroke } -> [ Draw_sdf { primitive; fill; stroke } ]
  | Panel { surface; border; children; _ } ->
      let border_intent =
        match border with
        | None -> []
        | Some stroke -> [ Draw_sdf { primitive = Sdf.rect ~width:1. ~height:1. ~radius:0.; fill = stroke; stroke = None } ]
      in
      Fill_surface surface :: border_intent @ List.concat_map intents_of_node children
  | Stack { children; _ } -> List.concat_map intents_of_node children

let intents frame = intents_of_node frame.root

let string_of_surface = function
  | Surface.Canvas -> "canvas"
  | Panel -> "panel"
  | Panel_alt -> "panel_alt"
  | Ink -> "ink"
  | Muted -> "muted"
  | Accent -> "accent"
  | Positive -> "positive"
  | Negative -> "negative"

let string_of_scale = function
  | Typography.Display -> "display"
  | Title -> "title"
  | Body -> "body"
  | Caption -> "caption"
  | Mono -> "mono"

let string_of_weight = function
  | Typography.Regular -> "regular"
  | Medium -> "medium"
  | Semibold -> "semibold"

let string_of_length = function
  | Length.Px value -> Printf.sprintf "px(%.2f)" value
  | Fill -> "fill"
  | Hug -> "hug"

let string_of_axis = function
  | Layout.Row -> "row"
  | Column -> "column"

let string_of_align = function
  | Layout.Start -> "start"
  | Center -> "center"
  | End -> "end"
  | Stretch -> "stretch"

let string_of_insets { Insets.top; right; bottom; left } =
  Printf.sprintf "{t=%.2f;r=%.2f;b=%.2f;l=%.2f}" top right bottom left

let string_of_layout { Layout.axis; gap; padding; width; height; align } =
  Printf.sprintf "{axis=%s;gap=%.2f;padding=%s;width=%s;height=%s;align=%s}"
    (string_of_axis axis) gap (string_of_insets padding) (string_of_length width)
    (string_of_length height) (string_of_align align)

let string_of_typography { Typography.scale; weight } =
  Printf.sprintf "{scale=%s;weight=%s}" (string_of_scale scale)
    (string_of_weight weight)

let string_of_primitive = function
  | Sdf.Rect { width; height; radius } ->
      Printf.sprintf "rect(%.2f,%.2f,%.2f)" width height radius
  | Circle { radius } -> Printf.sprintf "circle(%.2f)" radius
  | Line { x1; y1; x2; y2; thickness } ->
      Printf.sprintf "line(%.2f,%.2f,%.2f,%.2f,%.2f)" x1 y1 x2 y2 thickness

let rec signature_of_node = function
  | Empty -> "empty"
  | Label { content; tone; style } ->
      Printf.sprintf "label(%S,%s,%s)" content (string_of_surface tone)
        (string_of_typography style)
  | Shape { primitive; fill; stroke } ->
      let stroke_text =
        match stroke with
        | None -> "none"
        | Some surface -> string_of_surface surface
      in
      Printf.sprintf "shape(%s,%s,%s)" (string_of_primitive primitive)
        (string_of_surface fill) stroke_text
  | Panel { id; surface; border; layout; children } ->
      let id_text = Option.value ~default:"_" id in
      let border_text =
        match border with
        | None -> "none"
        | Some value -> string_of_surface value
      in
      Printf.sprintf "panel(%s,%s,%s,%s,[%s])" id_text
        (string_of_surface surface) border_text (string_of_layout layout)
        (String.concat ";" (List.map signature_of_node children))
  | Stack { layout; children } ->
      Printf.sprintf "stack(%s,[%s])" (string_of_layout layout)
        (String.concat ";" (List.map signature_of_node children))

let signature { width; height; root } =
  Printf.sprintf "frame(%d,%d,%s)" width height (signature_of_node root)

module Layout_box = struct
  type kind =
    | Box_empty
    | Box_label
    | Box_shape
    | Box_panel
    | Box_stack

  type t = {
    kind : kind;
    x : int;
    y : int;
    width : int;
    height : int;
    surface : Surface.t option;
  }
end

module Render_command = struct
  type t =
    | Fill_rect of {
        x : int;
        y : int;
        width : int;
        height : int;
        surface : Surface.t;
      }
    | Stroke_rect of {
        x : int;
        y : int;
        width : int;
        height : int;
        surface : Surface.t;
      }
    | Draw_text_at of {
        x : int;
        y : int;
        content : string;
        tone : Surface.t;
        style : Typography.t;
      }
    | Draw_sdf_at of {
        x : int;
        y : int;
        width : int;
        height : int;
        primitive : Sdf.primitive;
        fill : Surface.t;
        stroke : Surface.t option;
      }
end

module Batch = struct
  type t = {
    surface : Surface.t;
    command_count : int;
  }
end

type int_insets = {
  top : int;
  right : int;
  bottom : int;
  left : int;
}

type size = {
  width : int;
  height : int;
}

type placed =
  | PEmpty of {
      x : int;
      y : int;
      width : int;
      height : int;
    }
  | PLabel of {
      x : int;
      y : int;
      width : int;
      height : int;
      content : string;
      tone : Surface.t;
      style : Typography.t;
    }
  | PShape of {
      x : int;
      y : int;
      width : int;
      height : int;
      primitive : Sdf.primitive;
      fill : Surface.t;
      stroke : Surface.t option;
    }
  | PPanel of {
      x : int;
      y : int;
      width : int;
      height : int;
      surface : Surface.t;
      border : Surface.t option;
      children : placed list;
    }
  | PStack of {
      x : int;
      y : int;
      width : int;
      height : int;
      children : placed list;
    }

let list_max values =
  match values with
  | [] -> 0
  | head :: tail -> List.fold_left Stdlib.max head tail

let horizontal_units_of_float value =
  max 1 (int_of_float (ceil (value /. 16.)))

let vertical_units_of_float value =
  max 1 (int_of_float (ceil (value /. 16.)))

let spacing_units_of_float value =
  if value <= 0. then 0 else int_of_float (ceil (value /. 16.))

let int_insets_of_insets { Insets.top; right; bottom; left } =
  {
    top = spacing_units_of_float top;
    right = spacing_units_of_float right;
    bottom = spacing_units_of_float bottom;
    left = spacing_units_of_float left;
  }

let resolve_length horizontal length measured =
  match length with
  | Length.Px value ->
      let explicit =
        if horizontal then horizontal_units_of_float value
        else vertical_units_of_float value
      in
      max measured explicit
  | Fill
  | Hug ->
      measured

let size_of_primitive = function
  | Sdf.Rect { width; height; _ } ->
      {
        width = max 1 (int_of_float (ceil (width /. 32.)));
        height = vertical_units_of_float height;
      }
  | Circle { radius } ->
      let diameter = radius *. 2. in
      {
        width = max 1 (int_of_float (ceil (diameter /. 32.)));
        height = vertical_units_of_float diameter;
      }
  | Line { x1; y1; x2; y2; thickness } ->
      {
        width =
          max 1
            (int_of_float (ceil ((abs_float (x2 -. x1) +. thickness) /. 32.)));
        height = max 1 (vertical_units_of_float (abs_float (y2 -. y1) +. thickness));
      }

let rec measure_node = function
  | Empty -> { width = 0; height = 0 }
  | Label { content; _ } -> { width = max 1 (String.length content); height = 1 }
  | Shape { primitive; _ } -> size_of_primitive primitive
  | Panel { layout; children; _ } -> measure_container layout children
  | Stack { layout; children } -> measure_container layout children

and measure_container layout children =
  let child_sizes = List.map measure_node children in
  let gap = spacing_units_of_float layout.gap in
  let padding = int_insets_of_insets layout.padding in
  let child_widths = List.map (fun { width; _ } -> width) child_sizes in
  let child_heights = List.map (fun { height; _ } -> height) child_sizes in
  let child_count = List.length child_sizes in
  let main_width, main_height =
    match layout.axis with
    | Layout.Row ->
        ( List.fold_left ( + ) 0 child_widths + (max 0 (child_count - 1) * gap),
          list_max child_heights )
    | Column ->
        ( list_max child_widths,
          List.fold_left ( + ) 0 child_heights + (max 0 (child_count - 1) * gap) )
  in
  let measured_width = padding.left + main_width + padding.right in
  let measured_height = padding.top + main_height + padding.bottom in
  {
    width = resolve_length true layout.width measured_width;
    height = resolve_length false layout.height measured_height;
  }

let aligned_offset align remaining child_extent =
  match align with
  | Layout.Start
  | Stretch ->
      0
  | Center -> max 0 ((remaining - child_extent) / 2)
  | End -> max 0 (remaining - child_extent)

let rec place_node ?assigned node x y =
  let natural = measure_node node in
  let size =
    match assigned with
    | None -> natural
    | Some { width; height } ->
        { width = max natural.width width; height = max natural.height height }
  in
  match node with
  | Empty -> PEmpty { x; y; width = size.width; height = size.height }
  | Label { content; tone; style } ->
      PLabel
        {
          x;
          y;
          width = size.width;
          height = size.height;
          content;
          tone;
          style;
        }
  | Shape { primitive; fill; stroke } ->
      PShape
        {
          x;
          y;
          width = size.width;
          height = size.height;
          primitive;
          fill;
          stroke;
        }
  | Panel { surface; border; layout; children; _ } ->
      let children = place_children layout children x y size in
      PPanel
        {
          x;
          y;
          width = size.width;
          height = size.height;
          surface;
          border;
          children;
        }
  | Stack { layout; children } ->
      let children = place_children layout children x y size in
      PStack { x; y; width = size.width; height = size.height; children }

and place_children layout children x y size =
  let gap = spacing_units_of_float layout.gap in
  let padding = int_insets_of_insets layout.padding in
  let inner_x = x + padding.left in
  let inner_y = y + padding.top in
  let inner_width = max 0 (size.width - padding.left - padding.right) in
  let inner_height = max 0 (size.height - padding.top - padding.bottom) in
  let child_sizes = List.map measure_node children in
  let rec loop cursor acc remaining_children remaining_sizes =
    match (remaining_children, remaining_sizes) with
    | [], [] -> List.rev acc
    | child :: next_children, child_size :: next_sizes ->
        let assigned =
          match layout.axis with
          | Layout.Row ->
              {
                width = child_size.width;
                height =
                  (match layout.align with
                  | Stretch -> inner_height
                  | _ -> child_size.height);
              }
          | Column ->
              {
                width =
                  (match layout.align with
                  | Stretch -> inner_width
                  | _ -> child_size.width);
                height = child_size.height;
              }
        in
        let child_x, child_y =
          match layout.axis with
          | Layout.Row ->
              let offset =
                aligned_offset layout.align inner_height assigned.height
              in
              (inner_x + cursor, inner_y + offset)
          | Column ->
              let offset =
                aligned_offset layout.align inner_width assigned.width
              in
              (inner_x + offset, inner_y + cursor)
        in
        let next_cursor =
          match layout.axis with
          | Layout.Row -> cursor + assigned.width + gap
          | Column -> cursor + assigned.height + gap
        in
        loop next_cursor
          (place_node ~assigned child child_x child_y :: acc)
          next_children next_sizes
    | _ -> List.rev acc
  in
  loop 0 [] children child_sizes

let placed_of_frame (frame : frame) =
  let frame_size =
    {
      width = horizontal_units_of_float (float_of_int frame.width);
      height = vertical_units_of_float (float_of_int frame.height);
    }
  in
  place_node ~assigned:frame_size frame.root 0 0

let rec layout_boxes_of_placed = function
  | PEmpty { x; y; width; height } ->
      [
        {
          Layout_box.kind = Layout_box.Box_empty;
          x;
          y;
          width;
          height;
          surface = None;
        };
      ]
  | PLabel { x; y; width; height; tone; _ } ->
      [
        {
          kind = Layout_box.Box_label;
          x;
          y;
          width;
          height;
          surface = Some tone;
        };
      ]
  | PShape { x; y; width; height; fill; _ } ->
      [
        {
          kind = Layout_box.Box_shape;
          x;
          y;
          width;
          height;
          surface = Some fill;
        };
      ]
  | PPanel { x; y; width; height; surface; children; _ } ->
      { kind = Layout_box.Box_panel; x; y; width; height; surface = Some surface }
      :: List.concat_map layout_boxes_of_placed children
  | PStack { x; y; width; height; children } ->
      { kind = Layout_box.Box_stack; x; y; width; height; surface = None }
      :: List.concat_map layout_boxes_of_placed children

let rec render_commands_of_placed = function
  | PEmpty _ -> []
  | PLabel { x; y; content; tone; style; _ } ->
      [ Render_command.Draw_text_at { x; y; content; tone; style } ]
  | PShape { x; y; width; height; primitive; fill; stroke } ->
      [
        Render_command.Draw_sdf_at
          { x; y; width; height; primitive; fill; stroke };
      ]
  | PPanel { x; y; width; height; surface; border; children } ->
      let border_commands =
        match border with
        | None -> []
        | Some stroke ->
            [
              Render_command.Stroke_rect
                { x; y; width; height; surface = stroke };
            ]
      in
      Render_command.Fill_rect { x; y; width; height; surface }
      :: border_commands @ List.concat_map render_commands_of_placed children
  | PStack { children; _ } -> List.concat_map render_commands_of_placed children

let surface_of_render_command = function
  | Render_command.Fill_rect { surface; _ }
  | Render_command.Stroke_rect { surface; _ } ->
      surface
  | Render_command.Draw_text_at { tone; _ } -> tone
  | Render_command.Draw_sdf_at { fill; _ } -> fill

module Pipeline = struct
  let layout frame = layout_boxes_of_placed (placed_of_frame frame)
  let render_ir frame = render_commands_of_placed (placed_of_frame frame)

  let batch_plan frame =
    let commands = render_ir frame in
    let rec collapse current_surface current_count acc = function
      | [] -> (
          match current_surface with
          | None -> List.rev acc
          | Some surface ->
              List.rev ({ Batch.surface = surface; command_count = current_count } :: acc))
      | command :: rest ->
          let surface = surface_of_render_command command in
          match current_surface with
          | Some active when active = surface ->
              collapse (Some active) (current_count + 1) acc rest
          | Some active ->
              collapse (Some surface) 1
                ({ Batch.surface = active; command_count = current_count } :: acc)
                rest
          | None -> collapse (Some surface) 1 acc rest
    in
    collapse None 0 [] commands
end

module Reference_cpu = struct
  let surface_fill_glyph = function
    | Surface.Canvas -> ' '
    | Panel -> '.'
    | Panel_alt -> ':'
    | Ink -> ' '
    | Muted -> ' '
    | Accent -> '+'
    | Positive -> '='
    | Negative -> '-'

  let surface_border_glyph = function
    | Surface.Canvas -> ' '
    | Panel -> '#'
    | Panel_alt -> '#'
    | Ink -> '#'
    | Muted -> ':'
    | Accent -> '*'
    | Positive -> '+'
    | Negative -> '+'

  let make_canvas width height =
    Array.init height (fun _ -> Bytes.make width ' ')

  let set_char canvas x y char =
    if y >= 0 && y < Array.length canvas then
      let row = canvas.(y) in
      if x >= 0 && x < Bytes.length row then Bytes.set row x char

  let fill_rect canvas x y width height char =
    for row = y to (y + height) - 1 do
      for col = x to (x + width) - 1 do
        set_char canvas col row char
      done
    done

  let stroke_rect canvas x y width height char =
    if width > 0 && height > 0 then (
      for col = x to (x + width) - 1 do
        set_char canvas col y char;
        set_char canvas col (y + height - 1) char
      done;
      for row = y to (y + height) - 1 do
        set_char canvas x row char;
        set_char canvas (x + width - 1) row char
      done)

  let draw_text canvas x y content =
    String.iteri (fun index char -> set_char canvas (x + index) y char) content

  let draw_line canvas x y width height char =
    if width >= height then
      let row = y + (height / 2) in
      for col = x to (x + width) - 1 do
        set_char canvas col row char
      done
    else
      let col = x + (width / 2) in
      for row = y to (y + height) - 1 do
        set_char canvas col row char
      done

  let rstrip text =
    let rec find index =
      if index < 0 then ""
      else if text.[index] = ' ' then find (index - 1)
      else String.sub text 0 (index + 1)
    in
    find (String.length text - 1)

  let drop_trailing_blank_lines lines =
    let rec drop = function
      | [] -> []
      | line :: rest when line = "" -> drop rest
      | lines -> lines
    in
    lines |> List.rev |> drop |> List.rev

  let render (frame : frame) =
    let width = horizontal_units_of_float (float_of_int frame.width) in
    let height = vertical_units_of_float (float_of_int frame.height) in
    let canvas = make_canvas width height in
    Pipeline.render_ir frame
    |> List.iter (function
         | Render_command.Fill_rect { x; y; width; height; surface } ->
             fill_rect canvas x y width height (surface_fill_glyph surface)
         | Render_command.Stroke_rect { x; y; width; height; surface } ->
             stroke_rect canvas x y width height (surface_border_glyph surface)
         | Render_command.Draw_text_at { x; y; content; _ } ->
             draw_text canvas x y content
         | Render_command.Draw_sdf_at
             { x; y; width; height; primitive; fill; stroke } -> (
             match primitive with
             | Sdf.Line _ ->
                 draw_line canvas x y width height (surface_fill_glyph fill)
             | Rect _
             | Circle _ ->
                 fill_rect canvas x y width height (surface_fill_glyph fill);
                 match stroke with
                 | None -> ()
                 | Some surface ->
                     stroke_rect canvas x y width height
                       (surface_border_glyph surface)));
    canvas
    |> Array.to_list
    |> List.map Bytes.to_string
    |> List.map rstrip |> drop_trailing_blank_lines
end

module Diagnostics = struct
  type t = {
    signature : string;
    intent_count : int;
    fill_count : int;
    text_count : int;
    sdf_count : int;
    layout_box_count : int;
    render_command_count : int;
    batch_count : int;
    rendered_line_count : int;
  }

  let of_frame frame =
    let intents = intents frame in
    let layout_boxes = Pipeline.layout frame in
    let render_commands = Pipeline.render_ir frame in
    let batches = Pipeline.batch_plan frame in
    let rendered_lines = Reference_cpu.render frame in
    let fill_count, text_count, sdf_count =
      List.fold_left
        (fun (fills, texts, sdfs) -> function
          | Fill_surface _ -> (fills + 1, texts, sdfs)
          | Draw_text _ -> (fills, texts + 1, sdfs)
          | Draw_sdf _ -> (fills, texts, sdfs + 1))
        (0, 0, 0) intents
    in
    {
      signature = signature frame;
      intent_count = List.length intents;
      fill_count;
      text_count;
      sdf_count;
      layout_box_count = List.length layout_boxes;
      render_command_count = List.length render_commands;
      batch_count = List.length batches;
      rendered_line_count = List.length rendered_lines;
    }
end

module Store = struct
  type ('model, 'action) transition = {
    model : 'model;
    effects : 'action Effect.t list;
  }

  type ('model, 'action) spec = {
    update : 'action Event.t -> 'model -> ('model, 'action) transition;
    view : 'model -> node;
  }

  type ('model, 'action) t = {
    model : 'model;
    spec : ('model, 'action) spec;
  }

  let no_effects model = { model; effects = [] }
  let with_effects model effects = { model; effects }

  let create ~initial ~spec = { model = initial; spec }

  let model store = store.model

  let view store = store.spec.view store.model

  let dispatch store event =
    let next = store.spec.update event store.model in
    ({ store with model = next.model }, next.effects)

  let frame ~width ~height store = frame ~width ~height (view store)
  let signature ~width ~height store = signature (frame ~width ~height store)
end

module Prototype_ladder = struct
  type render_mode =
    | Reference_cpu
    | Throughput_cpu
    | Webgpu_host

  type model = {
    mid_price : int;
    selected_offset : int;
    zoom : int;
    render_mode : render_mode;
    status : string;
    last_event_at : int64;
    recent_actions : string list;
  }

  type action =
    | Nudge_mid of int
    | Move_selection of int
    | Zoom_by of int
    | Cycle_render_mode

  type command =
    | Step of action
    | Inspect
    | Reset
    | Help
    | Quit

  type report = {
    screen : string list;
    diagnostics : Diagnostics.t;
    summary : string;
  }

  type surface_snapshot = {
    id : string;
    title : string;
    lines : string list;
  }

  type session_context =
    | Live
    | Replay of {
        step : int;
        at : int64;
        action : string;
      }
    | Diagnostics

  type session = {
    context : session_context;
    frame : frame;
    screen : string list;
    diagnostics : Diagnostics.t;
    operator_diagnostics : Diagnostics.t;
    summary : string;
    surfaces : surface_snapshot list;
  }

  type outcome =
    | Continue of (model, action) Store.t * report
    | Stop

  let initial_model =
    {
      mid_price = 5000;
      selected_offset = 0;
      zoom = 2;
      render_mode = Reference_cpu;
      status = "boot";
      last_event_at = 0L;
      recent_actions = [ "t=0 boot" ];
    }

  let clamp ~min ~max value = Stdlib.max min (Stdlib.min max value)
  let recent_action_limit = 4

  let string_of_render_mode = function
    | Reference_cpu -> "reference-cpu"
    | Throughput_cpu -> "throughput-cpu"
    | Webgpu_host -> "webgpu-host"

  let string_of_action = function
    | Nudge_mid delta -> Printf.sprintf "nudge-mid(%d)" delta
    | Move_selection delta -> Printf.sprintf "move-selection(%d)" delta
    | Zoom_by delta -> Printf.sprintf "zoom-by(%d)" delta
    | Cycle_render_mode -> "cycle-render-mode"

  let history_label_of_action = function
    | Nudge_mid delta -> Printf.sprintf "mid%+d" delta
    | Move_selection delta -> Printf.sprintf "sel%+d" delta
    | Zoom_by delta -> Printf.sprintf "zoom%+d" delta
    | Cycle_render_mode -> "mode"

  let rec take count values =
    if count <= 0 then []
    else
      match values with
      | [] -> []
      | head :: tail -> head :: take (count - 1) tail

  let remember_action at action model =
    let entry = Printf.sprintf "t=%Ld %s" at (history_label_of_action action) in
    { model with recent_actions = take recent_action_limit (entry :: model.recent_actions) }

  let next_render_mode = function
    | Reference_cpu -> Throughput_cpu
    | Throughput_cpu -> Webgpu_host
    | Webgpu_host -> Reference_cpu

  let price_at model offset = model.mid_price + (offset * 5)

  let quantity seed offset zoom =
    let base = 12 + abs ((seed * 11) + (offset * 7)) in
    base * zoom

  let ascii_row model offset =
    let selected = if offset = model.selected_offset then ">" else " " in
    let price = price_at model offset in
    let bid_qty = quantity 3 offset model.zoom in
    let ask_qty = quantity 5 offset model.zoom in
    Printf.sprintf "%s %6d | bid %4d | ask %4d" selected price bid_qty ask_qty

  let row model offset =
    let selected = offset = model.selected_offset in
    let price = price_at model offset in
    let bid_qty = quantity 3 offset model.zoom in
    let ask_qty = quantity 5 offset model.zoom in
    let tone = if selected then Surface.Accent else Surface.Ink in
    panel
      ~surface:(if selected then Surface.Panel_alt else Surface.Panel)
      ?border:(if selected then Some Surface.Accent else None)
      ~layout:(Layout.row ~gap:8. ~padding:(Insets.uniform 6.) ())
      [
        label ~tone:Surface.Positive ~style:Typography.caption
          (Printf.sprintf "bid:%d" bid_qty);
        shape ~fill:Surface.Positive
          (Sdf.rect ~width:(float_of_int bid_qty) ~height:8. ~radius:2.);
        label ~tone ~style:Typography.mono (Printf.sprintf "%d" price);
        shape ~fill:Surface.Negative
          (Sdf.rect ~width:(float_of_int ask_qty) ~height:8. ~radius:2.);
        label ~tone:Surface.Negative ~style:Typography.caption
          (Printf.sprintf "ask:%d" ask_qty);
      ]

  let ascii_lines model =
    let offsets = List.init 9 (fun index -> 4 - index) in
    let header =
      Printf.sprintf "mode=%s mid=%d zoom=%d t=%Ld status=%s"
        (string_of_render_mode model.render_mode)
        model.mid_price model.zoom model.last_event_at model.status
    in
    let commands =
      "commands: k=up j=down h=mid-5 l=mid+5 -=zoom-out +=zoom-in m=mode r=reset q=quit"
    in
    "Visual OCaml Prototype Ladder" :: header :: commands
    :: List.map (ascii_row model) offsets

  let command_help =
    [
      "commands:";
      "  up | k                move selection up";
      "  down | j              move selection down";
      "  select <n>            move selection by signed offset";
      "  mid <n>               nudge mid price by signed amount";
      "  zoom <n>              change zoom by signed amount";
      "  mode | m              cycle render mode";
      "  inspect               show current report";
      "  reset | r             reset session";
      "  help                  show this help";
      "  quit | q              stop session";
    ]

  let ladder_view model =
    let offsets = List.init 9 (fun index -> 4 - index) in
    panel
      ~id:"prototype-ladder"
      ~surface:Surface.Canvas
      ~layout:(Layout.column ~gap:10. ~padding:(Insets.uniform 16.) ())
      [
        panel
          ~surface:Surface.Panel
          ~layout:(Layout.column ~gap:4. ~padding:(Insets.uniform 8.) ())
          [
            label ~tone:Surface.Ink ~style:Typography.title
              "Visual OCaml Prototype Ladder";
            label ~tone:Surface.Muted ~style:Typography.caption
              (Printf.sprintf "mode=%s mid=%d zoom=%d t=%Ld status=%s"
                 (string_of_render_mode model.render_mode)
                 model.mid_price model.zoom model.last_event_at model.status);
          ];
        panel
          ~surface:Surface.Panel
          ~layout:(Layout.column ~gap:4. ~padding:(Insets.uniform 8.) ())
          (List.map (row model) offsets);
      ]

  let market_summary_lines model =
    let selected_price = price_at model model.selected_offset in
    let selected_bid = quantity 3 model.selected_offset model.zoom in
    let selected_ask = quantity 5 model.selected_offset model.zoom in
    [
      Printf.sprintf "mode %s" (string_of_render_mode model.render_mode);
      Printf.sprintf "mid %d selected %d" model.mid_price selected_price;
      Printf.sprintf "zoom %d status %s" model.zoom model.status;
      Printf.sprintf "bid %d ask %d" selected_bid selected_ask;
    ]

  let market_summary model =
    let lines = market_summary_lines model in
    panel
      ~surface:Surface.Panel_alt
      ~layout:(Layout.column ~gap:0. ~padding:(Insets.uniform 8.) ())
      (label ~tone:Surface.Ink ~style:Typography.title "Market Summary"
      :: List.map (label ~tone:Surface.Ink ~style:Typography.mono) lines)

  let summary model ({ Diagnostics.intent_count; _ } : Diagnostics.t) =
    Printf.sprintf "summary: mode=%s mid=%d selected=%d zoom=%d intents=%d"
      (string_of_render_mode model.render_mode)
      model.mid_price model.selected_offset model.zoom intent_count

  let inspector_lines (diagnostics : Diagnostics.t) =
    [
      Printf.sprintf "l=%d r=%d b=%d n=%d"
        diagnostics.Diagnostics.layout_box_count
        diagnostics.render_command_count diagnostics.batch_count
        diagnostics.rendered_line_count;
      Printf.sprintf "signature=%s"
        (String.sub diagnostics.Diagnostics.signature 0
           (min 28 (String.length diagnostics.signature)));
      Printf.sprintf "intents=%d fills=%d text=%d sdf=%d"
        diagnostics.intent_count diagnostics.fill_count
        diagnostics.text_count diagnostics.sdf_count;
    ]

  let inspector (diagnostics : Diagnostics.t) =
    let lines = inspector_lines diagnostics in
    panel
      ~surface:Surface.Panel_alt
      ~layout:(Layout.column ~gap:0. ~padding:(Insets.uniform 8.) ())
      (label ~tone:Surface.Ink ~style:Typography.title "Inspector"
      :: List.mapi
           (fun index line ->
             label
               ~tone:(if index = 0 then Surface.Ink else Surface.Muted)
               ~style:Typography.caption line)
           lines)

  let recent_action_lines model =
    match model.recent_actions with
    | [] -> [ "no actions yet" ]
    | actions -> actions

  let recent_actions_panel model =
    let entries = recent_action_lines model in
    panel
      ~surface:Surface.Panel
      ~layout:(Layout.column ~gap:0. ~padding:(Insets.uniform 8.) ())
      (label ~tone:Surface.Ink ~style:Typography.title "Recent Actions"
      :: List.map
           (fun entry -> label ~tone:Surface.Ink ~style:Typography.caption entry)
           entries)

  let surface_snapshots model operator_diagnostics =
    [
      {
        id = "ladder";
        title = "Prototype Ladder";
        lines = ascii_lines model;
      };
      {
        id = "market-summary";
        title = "Market Summary";
        lines = market_summary_lines model;
      };
      {
        id = "inspector";
        title = "Inspector";
        lines = inspector_lines operator_diagnostics;
      };
      {
        id = "recent-actions";
        title = "Recent Actions";
        lines = recent_action_lines model;
      };
    ]

  let workstation_frame_with_operator_diagnostics store operator_diagnostics =
    frame ~width:1280 ~height:640
      (panel
         ~id:"prototype-workstation"
         ~surface:Surface.Canvas
         ~layout:(Layout.row ~gap:12. ~padding:(Insets.uniform 16.) ~align:Stretch ())
         [ panel
             ~surface:Surface.Panel
             ~layout:(Layout.column ~padding:(Insets.uniform 4.) ())
             [ ladder_view (Store.model store) ];
           panel
             ~surface:Surface.Panel
             ~layout:(Layout.column ~gap:8. ~padding:(Insets.uniform 4.) ())
             [
               market_summary (Store.model store);
               inspector operator_diagnostics;
               recent_actions_panel (Store.model store);
             ] ])

  let workstation_frame store =
    let operator_frame = Store.frame ~width:640 ~height:640 store in
    let operator_diagnostics = Diagnostics.of_frame operator_frame in
    workstation_frame_with_operator_diagnostics store operator_diagnostics

  let session ?(context = Live) store =
    let operator_frame = Store.frame ~width:640 ~height:640 store in
    let operator_diagnostics = Diagnostics.of_frame operator_frame in
    let frame =
      workstation_frame_with_operator_diagnostics store operator_diagnostics
    in
    let diagnostics = Diagnostics.of_frame frame in
    {
      context;
      frame;
      screen = Reference_cpu.render frame;
      diagnostics;
      operator_diagnostics;
      summary = summary (Store.model store) diagnostics;
      surfaces = surface_snapshots (Store.model store) operator_diagnostics;
    }

  let report store =
    let bridge = session store in
    {
      screen = bridge.screen;
      diagnostics = bridge.diagnostics;
      summary = bridge.summary;
    }

  let parse_int text =
    match int_of_string_opt text with
    | Some value -> Ok value
    | None -> Error (Printf.sprintf "expected signed integer, got %S" text)

  let parse_command input =
    let words =
      input |> String.trim |> String.split_on_char ' '
      |> List.filter (fun part -> part <> "")
    in
    match words with
    | [] -> Ok Inspect
    | [ ("k" | "up") ] -> Ok (Step (Move_selection 1))
    | [ ("j" | "down") ] -> Ok (Step (Move_selection (-1)))
    | [ ("h" | "left") ] -> Ok (Step (Nudge_mid (-5)))
    | [ ("l" | "right") ] -> Ok (Step (Nudge_mid 5))
    | [ "-" ] -> Ok (Step (Zoom_by (-1)))
    | [ "+" ] -> Ok (Step (Zoom_by 1))
    | [ ("m" | "mode") ] -> Ok (Step Cycle_render_mode)
    | [ ("r" | "reset") ] -> Ok Reset
    | [ ("q" | "quit") ] -> Ok Quit
    | [ "inspect" ] -> Ok Inspect
    | [ "help" ] -> Ok Help
    | [ "select"; delta ] -> parse_int delta |> Result.map (fun n -> Step (Move_selection n))
    | [ "mid"; delta ] -> parse_int delta |> Result.map (fun n -> Step (Nudge_mid n))
    | [ "zoom"; delta ] -> parse_int delta |> Result.map (fun n -> Step (Zoom_by n))
    | _ -> Error (Printf.sprintf "unknown command: %S" input)

  let view = ladder_view

  let update ({ Event.at; action } : action Event.t) model =
    let last_event_at = Time_ns.to_int64 at in
    match action with
    | Nudge_mid delta ->
        let model =
          {
            model with
            mid_price = model.mid_price + delta;
            status = Printf.sprintf "mid-shift:%d" delta;
            last_event_at;
          }
          |> remember_action last_event_at action
        in
        Store.no_effects model
    | Move_selection delta ->
        let model =
          {
            model with
            selected_offset =
              clamp ~min:(-4) ~max:4 (model.selected_offset + delta);
            status = Printf.sprintf "selection:%+d" delta;
            last_event_at;
          }
          |> remember_action last_event_at action
        in
        Store.no_effects model
    | Zoom_by delta ->
        let model =
          {
            model with
            zoom = clamp ~min:1 ~max:6 (model.zoom + delta);
            status = Printf.sprintf "zoom:%+d" delta;
            last_event_at;
          }
          |> remember_action last_event_at action
        in
        Store.no_effects model
    | Cycle_render_mode ->
        let model =
          {
            model with
            render_mode = next_render_mode model.render_mode;
            status = "mode-cycle";
            last_event_at;
          }
          |> remember_action last_event_at action
        in
        Store.no_effects model

  let spec = { Store.update; view }
  let create () = Store.create ~initial:initial_model ~spec

  let eval ~now store = function
    | Quit -> Stop
    | Help ->
        let base = report store in
        Continue (store, { base with screen = command_help @ [ "" ] @ base.screen })
    | Inspect -> Continue (store, report store)
    | Reset ->
        let store = create () in
        Continue (store, report store)
    | Step action ->
        let store, _effects = Store.dispatch store (Event.create ~at:now action) in
        Continue (store, report store)

  type snapshot = {
    step : int;
    at : int64;
    action : string;
    signature : string;
    effect_count : int;
    session : session;
  }

  let replay_script script =
    let initial_store = create () in
    let initial_session =
      session ~context:(Replay { step = 0; at = 0L; action = "initial" })
        initial_store
    in
    let initial =
      {
        step = 0;
        at = 0L;
        action = "initial";
        signature = initial_session.diagnostics.signature;
        effect_count = 0;
        session = initial_session;
      }
    in
    let _, snapshots =
      List.fold_left
        (fun (store, snapshots) (index, (timestamp, action)) ->
          let store, effects =
            Store.dispatch store
              (Event.create ~at:(Time_ns.of_int64_exn timestamp) action)
          in
          let action_name = string_of_action action in
          let bridge =
            session
              ~context:
                (Replay { step = index + 1; at = timestamp; action = action_name })
              store
          in
          let snapshot =
            {
              step = index + 1;
              at = timestamp;
              action = action_name;
              signature = bridge.diagnostics.signature;
              effect_count = List.length effects;
              session = bridge;
            }
          in
          (store, snapshot :: snapshots))
        (initial_store, []) (List.mapi (fun index event -> (index, event)) script)
    in
    initial :: List.rev snapshots
end
