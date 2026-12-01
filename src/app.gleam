//// Animator -- an application for program-generated drawings.

import builtins
import data.{type Library}
import drawing
import editor
import errors
import gleam/float
import gleam/int
import gleam/list
import gleam/result
import gleam/string
import lustre
import lustre/attribute as attr
import lustre/effect.{type Effect}
import lustre/element.{type Element}
import lustre/element/html
import lustre/event
import parser
import render
import shape.{type Path}

/// Your app's public address, once you've deployed it in Problem 13, such as
/// "https://your-username.github.io/animator/".
pub const public_url = "https://kasturiabhinav.github.io/animator/"

/// Set to True if you would like your app's URL included in the course gallery.
pub const include_app_in_gallery = False

/// A link to your video from Problem 14, which anyone with the link can watch.
pub const video_url = "https://drive.google.com/file/d/1wFUEL5ZUANzGO0MkmGr0_qwMjCSeAksv/view?usp=sharing"

/// Set to True if you would like your video included in the course gallery.
pub const include_video_in_gallery = False

const default_code = "fn draw(shape_slider: Int) -> List(Path) {\n  [Path(Line(Point(0, 0), Point(100, 100)), 0, 10, 2)]\n}\n"

const new_drawing_value = "__new_drawing__"

const path_color = "#f2c66d"

// ── Model ──────────────────────────────────────────────────────────────────────

pub type Model {
  Model(
    source: String,
    code_open: Bool,
    error: String,
    shape_slider: Int,
    speed: Float,
    library: Library,
  )
}

pub type Msg {
  SetCode(String)
  SetShapeSlider(String)
  SetSpeed(String)
  SelectDrawing(String)
  ResetAnimation
  ToggleCode
}

// ── Init ───────────────────────────────────────────────────────────────────────

pub fn init(_flags: Nil) -> #(Model, Effect(Msg)) {
  let library = data.load_library()
  let source = case data.source(library, library.selected) {
    Ok(source) -> source
    Error(Nil) -> default_code
  }
  let model =
    Model(
      source: source,
      code_open: True,
      error: "",
      shape_slider: 50,
      speed: 1.0,
      library: library,
    )
  let #(model, animation) = evaluate(model, source)
  #(
    model,
    effect.batch([
      editor.mount(source, SetCode),
      save_library_effect(library),
      set_speed_effect(1.0),
      animation,
    ]),
  )
}

// Parse and evaluate a draw function at the given shape-slider value.
fn run_source(shape_slider: Int, source: String) -> Result(List(Path), String) {
  case parser.parse_program(source, builtins.global_frame()) {
    Error(msg) -> Error(msg)
    Ok(program) ->
      drawing.try_draw(shape_slider, program)
      |> result.map_error(errors.error_message)
  }
}

// ── Update ─────────────────────────────────────────────────────────────────────

pub fn update(model: Model, msg: Msg) -> #(Model, Effect(Msg)) {
  case msg {
    ToggleCode -> #(Model(..model, code_open: !model.code_open), effect.none())

    ResetAnimation -> #(model, reset_effect())

    // Edits are saved immediately, even when they do not parse or evaluate.
    SetCode(text) -> {
      let library = data.update_source(model.library, text)
      data.save_library(library)
      evaluate(Model(..model, source: text, library: library), text)
    }

    SetShapeSlider(value) ->
      case int.parse(value) {
        Ok(shape_slider) ->
          evaluate(Model(..model, shape_slider: shape_slider), model.source)
        Error(Nil) -> #(model, effect.none())
      }

    SetSpeed(value) ->
      case parse_speed(value) {
        Ok(speed) -> #(Model(..model, speed: speed), set_speed_effect(speed))
        Error(Nil) -> #(model, effect.none())
      }

    SelectDrawing(value) ->
      case value == new_drawing_value {
        True -> create_drawing(model)
        False -> open_drawing(model, value)
      }
  }
}

// Range inputs stringify whole-number positions without a decimal point. The
// standard library's float parser only accepts decimal strings, so accept an
// integer as a fallback for values such as the slider's -3 and 3 endpoints.
fn parse_speed(value: String) -> Result(Float, Nil) {
  case float.parse(value) {
    Ok(speed) -> Ok(speed)
    Error(Nil) -> int.parse(value) |> result.map(int.to_float)
  }
}

fn create_drawing(model: Model) -> #(Model, Effect(Msg)) {
  let name = data.prompt_drawing_name() |> string.trim
  case name == "" {
    True -> #(model, effect.none())
    False -> {
      let library = data.add(model.library, name, default_code)
      data.save_library(library)
      open_saved_drawing(model, library)
    }
  }
}

fn open_drawing(model: Model, name: String) -> #(Model, Effect(Msg)) {
  let library = data.select(model.library, name)
  case library.selected == model.library.selected {
    // Avoid destroying editor undo history for an unknown or unchanged selection.
    True -> #(model, effect.none())
    False -> {
      data.save_library(library)
      open_saved_drawing(model, library)
    }
  }
}

fn open_saved_drawing(model: Model, library: Library) -> #(Model, Effect(Msg)) {
  case data.source(library, library.selected) {
    Error(Nil) -> #(model, effect.none())
    Ok(source) -> {
      let #(next, animation) =
        evaluate(Model(..model, source: source, library: library), source)
      #(next, effect.batch([editor.mount(source, SetCode), animation]))
    }
  }
}

// Evaluate source and synchronize the imperative canvas. Resetting here makes
// every edit and shape-slider change visibly replay from the beginning.
fn evaluate(model: Model, source: String) -> #(Model, Effect(Msg)) {
  case run_source(model.shape_slider, source) {
    Ok(paths) -> #(
      Model(..model, source: source, error: ""),
      drawing_effect(paths),
    )
    Error(message) -> #(
      Model(..model, source: source, error: message),
      drawing_effect([]),
    )
  }
}

fn drawing_effect(paths: List(Path)) -> Effect(Msg) {
  effect.from(fn(_dispatch) {
    let rendered =
      list.map(paths, fn(path) { render.render_path(path, path_color) })
    render.reset_clock()
    render.set_drawing(rendered)
  })
}

fn set_speed_effect(speed: Float) -> Effect(Msg) {
  effect.from(fn(_dispatch) { render.set_speed(speed) })
}

fn save_library_effect(library: Library) -> Effect(Msg) {
  effect.from(fn(_dispatch) { data.save_library(library) })
}

fn reset_effect() -> Effect(Msg) {
  effect.from(fn(_dispatch) { render.reset_clock() })
}

// ── View ───────────────────────────────────────────────────────────────────────

pub fn view(model: Model) -> Element(Msg) {
  let app_class = case model.code_open {
    True -> "app"
    False -> "app code-hidden"
  }
  html.div([attr.class(app_class)], [
    html.div([attr.class("code-col")], [editor.view_panel(ToggleCode)]),
    view_anim(model),
  ])
}

fn view_anim(model: Model) -> Element(Msg) {
  html.div([attr.class("canvas-area")], [
    view_reveal_code(model),
    view_controls(model),
    html.div([attr.class("canvas-stage")], [
      html.canvas([
        attr.id("animation-canvas"),
        attr.class("canvas"),
        attr.attribute("aria-label", "Animated drawing"),
      ]),
    ]),
    view_error(model.error),
  ])
}

fn view_controls(model: Model) -> Element(Msg) {
  html.div([attr.class("control-panel")], [
    html.label([attr.class("drawing-picker")], [
      html.span([attr.class("control-label")], [html.text("Drawing")]),
      html.select(
        [
          attr.attribute("data-test-id", "drawing-select"),
          attr.attribute("aria-label", "Drawing"),
          attr.value(model.library.selected),
          event.on_change(SelectDrawing),
        ],
        list.append(
          list.map(model.library.drawings, fn(drawing) {
            html.option(
              [
                attr.value(drawing.name),
                attr.selected(drawing.name == model.library.selected),
              ],
              drawing.name,
            )
          }),
          [html.option([attr.value(new_drawing_value)], "+ New drawing…")],
        ),
      ),
    ]),
    view_slider(
      label: "Shape",
      value: int.to_string(model.shape_slider),
      minimum: "0",
      maximum: "100",
      step: "1",
      test_id: "shape-slider",
      on_input: SetShapeSlider,
    ),
    view_slider(
      label: "Speed",
      value: float.to_string(model.speed),
      minimum: "-3",
      maximum: "3",
      step: "0.25",
      test_id: "speed-slider",
      on_input: SetSpeed,
    ),
    html.button(
      [
        attr.class("icon-btn reset-btn"),
        attr.attribute("title", "Restart animation"),
        attr.attribute("aria-label", "Restart animation"),
        event.on_click(ResetAnimation),
      ],
      [html.text("↺")],
    ),
  ])
}

fn view_slider(
  label label: String,
  value value: String,
  minimum minimum: String,
  maximum maximum: String,
  step step: String,
  test_id test_id: String,
  on_input on_input: fn(String) -> Msg,
) -> Element(Msg) {
  html.label([attr.class("slider-control")], [
    html.span([attr.class("control-label")], [html.text(label)]),
    html.input([
      attr.type_("range"),
      attr.min(minimum),
      attr.max(maximum),
      attr.step(step),
      attr.value(value),
      attr.attribute("data-test-id", test_id),
      attr.attribute("aria-label", label),
      event.on_input(on_input),
    ]),
    html.output([attr.class("control-value")], [html.text(value)]),
  ])
}

fn view_error(message: String) -> Element(Msg) {
  case message == "" {
    True -> element.none()
    False -> html.pre([attr.class("output error-output")], [html.text(message)])
  }
}

fn view_reveal_code(model: Model) -> Element(Msg) {
  case model.code_open {
    True -> element.none()
    False ->
      html.button(
        [
          attr.class("icon-btn reveal-code"),
          attr.attribute("title", "Show code"),
          event.on_click(ToggleCode),
        ],
        [html.text("⟩")],
      )
  }
}

// ── Main ───────────────────────────────────────────────────────────────────────

pub fn main() -> Nil {
  let app = lustre.application(init, update, view)
  let assert Ok(_) = lustre.start(app, "#app", Nil)
  Nil
}
