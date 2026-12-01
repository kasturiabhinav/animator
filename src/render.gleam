//// Convert each shape into a list of points called a RenderPath.

import geometry
import shape.{type Path, type Point, Circle, Color, Line, Polygon, Quadratic}

/// One path as canvas.mjs setDrawing consumes it (field by field): the
/// polyline, stroke colour/width, and the start and end times (in tenths of a second)
/// between which the reveal runs — so the renderer's clock needs no shape
/// knowledge.
pub type RenderPath {
  RenderPath(
    points: List(Point),
    thickness: Float,
    color: String,
    start: Float,
    end: Float,
  )
}

// ── The canvas (canvas.mjs) ───────────────────────────────────────────────────

/// Replace the drawing being animated in the page's
/// `<canvas id="animation-canvas">` element. If that element doesn't appear within
/// about 10 seconds, this logs an error to the browser console. This keeps the
/// current time, so a drawing that replaces a finished one appears complete. To
/// animate it from the start, also call reset_clock.
@external(javascript, "./canvas.mjs", "setDrawing")
pub fn set_drawing(paths: List(RenderPath)) -> Nil

/// Set the animation's speed, as a multiple of its normal speed: 1.0 is normal and
/// is where it starts, 0.0 pauses, and a negative rate plays it backward.
/// Time stops at the start of the drawing and when its last path finishes, so
/// playing a finished drawing again takes a call to reset_clock.
@external(javascript, "./canvas.mjs", "setSpeed")
pub fn set_speed(rate: Float) -> Nil

/// Jump the animation back to its start, where the canvas is empty.
@external(javascript, "./canvas.mjs", "resetClock")
pub fn reset_clock() -> Nil

pub fn render_path(path: Path, color: String) -> RenderPath {
  RenderPath(
    shape_points(path.shape),
    path.thickness,
    shape_color(path.shape, color),
    path.start,
    path.end,
  )
}

// Color is a transparent wrapper for geometry. Looking only at the first
// wrapper makes the outermost Color win when users deliberately nest them.
fn shape_color(shape: shape.Shape, fallback: String) -> String {
  case shape {
    Color(_, palette_index) -> palette_color(palette_index)
    _ -> fallback
  }
}

fn shape_points(shape: shape.Shape) -> List(Point) {
  case shape {
    Line(a, b) -> [a, b]
    Circle(center, radius) -> geometry.circle(center, radius)
    Quadratic(start, control, end) -> geometry.quadratic(start, control, end)
    Polygon(center, radius, sides, rotation) ->
      geometry.polygon(center, radius, sides, rotation)
    Color(inner, _) -> shape_points(inner)
  }
}

/// The ten-color studio palette. Any integer is accepted: indices wrap in both
/// directions, so generated colors never need bounds checks in user programs.
pub fn palette_color(index: Int) -> String {
  let wrapped = index % 10
  let normalized = case wrapped < 0 {
    True -> wrapped + 10
    False -> wrapped
  }
  case normalized {
    0 -> "#f2c66d"
    1 -> "#ff6b6b"
    2 -> "#ff9f43"
    3 -> "#feca57"
    4 -> "#1dd1a1"
    5 -> "#48dbfb"
    6 -> "#54a0ff"
    7 -> "#a29bfe"
    8 -> "#f368e0"
    _ -> "#f8f9fa"
  }
}
