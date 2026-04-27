module Length : sig
  type t =
    | Px of float
    | Fill
    | Hug

  val px : float -> t
end

module Insets : sig
  type t = {
    top : float;
    right : float;
    bottom : float;
    left : float;
  }

  val uniform : float -> t
end

module Surface : sig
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

module Color : sig
  type t = {
    red : int;
    green : int;
    blue : int;
    alpha : int;
  }

  val to_hex_rgba : t -> string
end

module Time_ns : sig
  type t

  val zero : t
  val of_int64_exn : int64 -> t
  val to_int64 : t -> int64
  val add : t -> int64 -> t
  val compare : t -> t -> int
end

module Event : sig
  type 'action t = {
    at : Time_ns.t;
    action : 'action;
  }

  val create : at:Time_ns.t -> 'action -> 'action t
end

module Effect : sig
  type 'action t =
    | Ignore
    | Emit of 'action
    | Batch of 'action t list

  val none : 'action t
  val emit : 'action -> 'action t
  val batch : 'action t list -> 'action t
end

module Typography : sig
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

  val display : t
  val title : t
  val body : t
  val caption : t
  val mono : t
end

module Theme : sig
  val resolve_surface : Surface.t -> Color.t
end

module Layout : sig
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

  val row :
    ?gap:float ->
    ?padding:Insets.t ->
    ?width:Length.t ->
    ?height:Length.t ->
    ?align:align ->
    unit ->
    t

  val column :
    ?gap:float ->
    ?padding:Insets.t ->
    ?width:Length.t ->
    ?height:Length.t ->
    ?align:align ->
    unit ->
    t
end

module Sdf : sig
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

  val rect : width:float -> height:float -> radius:float -> primitive
  val circle : radius:float -> primitive
  val line : x1:float -> y1:float -> x2:float -> y2:float -> thickness:float -> primitive
end

type node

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

val empty : node

val label : tone:Surface.t -> style:Typography.t -> string -> node

val shape : ?stroke:Surface.t -> fill:Surface.t -> Sdf.primitive -> node

val panel :
  ?id:string ->
  ?border:Surface.t ->
  surface:Surface.t ->
  layout:Layout.t ->
  node list ->
  node

val stack : layout:Layout.t -> node list -> node

val frame : width:int -> height:int -> node -> frame

val intents : frame -> intent list

val signature : frame -> string

module Layout_box : sig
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

module Render_command : sig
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

module Batch : sig
  type t = {
    surface : Surface.t;
    command_count : int;
  }
end

module Pipeline : sig
  val layout : frame -> Layout_box.t list
  val render_ir : frame -> Render_command.t list
  val batch_plan : frame -> Batch.t list
end

module Reference_cpu : sig
  val render : frame -> string list
end

module Diagnostics : sig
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

  val of_frame : frame -> t
end

module Store : sig
  type ('model, 'action) transition = {
    model : 'model;
    effects : 'action Effect.t list;
  }

  type ('model, 'action) spec = {
    update : 'action Event.t -> 'model -> ('model, 'action) transition;
    view : 'model -> node;
  }

  type ('model, 'action) t

  val no_effects : 'model -> ('model, 'action) transition
  val with_effects :
    'model -> 'action Effect.t list -> ('model, 'action) transition
  val create : initial:'model -> spec:('model, 'action) spec -> ('model, 'action) t
  val model : ('model, 'action) t -> 'model
  val view : ('model, 'action) t -> node
  val dispatch :
    ('model, 'action) t ->
    'action Event.t ->
    ('model, 'action) t * 'action Effect.t list
  val frame : width:int -> height:int -> ('model, 'action) t -> frame
  val signature : width:int -> height:int -> ('model, 'action) t -> string
end

module Prototype_ladder : sig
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

  val initial_model : model
  val string_of_render_mode : render_mode -> string
  val string_of_action : action -> string
  val update : action Event.t -> model -> (model, action) Store.transition
  val view : model -> node
  val spec : (model, action) Store.spec
  val create : unit -> (model, action) Store.t
  val ascii_lines : model -> string list
  val command_help : string list
  val parse_command : string -> (command, string) result
  val workstation_frame : (model, action) Store.t -> frame
  val session : ?context:session_context -> (model, action) Store.t -> session
  val report : (model, action) Store.t -> report
  val eval : now:Time_ns.t -> (model, action) Store.t -> command -> outcome

  type snapshot = {
    step : int;
    at : int64;
    action : string;
    signature : string;
    effect_count : int;
    session : session;
  }

  val replay_script : (int64 * action) list -> snapshot list
end
