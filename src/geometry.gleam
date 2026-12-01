//// Sampling helpers for the extended shapes. The canvas renderer consumes
//// polylines, so this is the single boundary where analytic geometry becomes a
//// sequence of points that can be progressively revealed.

import gleam/int
import shape.{type Point, Point}

const tau = 6.283185307179586

const circle_segments = 96

const curve_segments = 64

@external(javascript, "./geometry_ffi.mjs", "sin")
fn sin(angle: Float) -> Float

@external(javascript, "./geometry_ffi.mjs", "cos")
fn cos(angle: Float) -> Float

/// Sample a closed circle with enough segments to remain smooth at the largest
/// canvas size supported by the interface.
pub fn circle(center: Point, radius: Float) -> List(Point) {
  radial_points(center, radius, circle_segments, 0.0, 0)
}

/// Sample a regular polygon, including its first vertex again at the end so the
/// last edge closes as part of the animation. Rotation is measured in degrees.
pub fn polygon(
  center: Point,
  radius: Float,
  sides: Int,
  rotation: Float,
) -> List(Point) {
  let radians = rotation *. tau /. 360.0
  radial_points(center, radius, sides, radians, 0)
}

fn radial_points(
  center: Point,
  radius: Float,
  segments: Int,
  rotation: Float,
  index: Int,
) -> List(Point) {
  case index > segments {
    True -> []
    False -> {
      let angle =
        rotation +. int.to_float(index) *. tau /. int.to_float(segments)
      let point =
        Point(
          center.x +. cos(angle) *. radius,
          center.y +. sin(angle) *. radius,
        )
      [point, ..radial_points(center, radius, segments, rotation, index + 1)]
    }
  }
}

/// Sample the quadratic Bézier from start to end through control.
pub fn quadratic(start: Point, control: Point, end: Point) -> List(Point) {
  quadratic_points(start, control, end, 0)
}

fn quadratic_points(
  start: Point,
  control: Point,
  end: Point,
  index: Int,
) -> List(Point) {
  case index > curve_segments {
    True -> []
    False -> {
      let t = int.to_float(index) /. int.to_float(curve_segments)
      let one_minus_t = 1.0 -. t
      let a = one_minus_t *. one_minus_t
      let b = 2.0 *. one_minus_t *. t
      let c = t *. t
      let point =
        Point(
          a *. start.x +. b *. control.x +. c *. end.x,
          a *. start.y +. b *. control.y +. c *. end.y,
        )
      [point, ..quadratic_points(start, control, end, index + 1)]
    }
  }
}
