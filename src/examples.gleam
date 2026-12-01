//// The drawings that a browser with no saved library starts with: each one's
//// name and source.

pub const all = [
  #(
    "fan",
    "fn draw(shape_slider: Int) -> List(Path) {
  fan(30, Point(-200, -200))
}

fn fan(n: Int, start: Point) -> List(Path) {
  case n > 0 {
    True -> [Path(Line(start, Point(n * 10, 200)), 0, 30, 3), ..fan(n - 1, start)]
    False -> []
  }
}
",
  ),
  #(
    "square_spiral",
    "fn draw(shape_slider: Int) -> List(Path) {
  let turns = 20 + shape_slider / 4
  spiral(Point(0, 0), Point(1, 0), 0, turns)
}

fn spiral(p: Point, d: Point, i: Int, n: Int) -> List(Path) {
  case i == n {
    True -> []
    False -> {
      let len = { i / 2 + 1 } * 24
      let q = Point(p.x + d.x * len, p.y + d.y * len)
      [
        Path(Line(p, q), i * 3, i * 3 + 3, 3),
        ..spiral(q, Point(0 - d.y, d.x), i + 1, n)
      ]
    }
  }
}
",
  ),
  #(
    "string_art",
    "fn draw(shape_slider: Int) -> List(Path) {
  let n = 8 + shape_slider / 10
  list.flatten([
    quadrant(1, 1, n, 0),
    quadrant(-1, 1, n, n + 1),
    quadrant(-1, -1, n, { n + 1 } * 2),
    quadrant(1, -1, n, { n + 1 } * 3),
  ])
}

fn quadrant(sx: Int, sy: Int, n: Int, base: Int) -> List(Path) {
  strings(0, sx, sy, n, base)
}

fn strings(i: Int, sx: Int, sy: Int, n: Int, base: Int) -> List(Path) {
  case i > n {
    True -> []
    False -> {
      let a = Point(sx * 420 * i / n, 0)
      let b = Point(0, sy * 420 * { n - i } / n)
      let t = { base + i } * 2
      [Path(Line(a, b), t, t + 8, 2), ..strings(i + 1, sx, sy, n, base)]
    }
  }
}
",
  ),
  #(
    "tree",
    "fn draw(shape_slider: Int) -> List(Path) {
  let depth = 4 + shape_slider / 20
  branch(Point(0, 420), Point(0, -220), 0, depth)
}

fn branch(p: Point, d: Point, level: Int, depth: Int) -> List(Path) {
  case level == depth {
    True -> []
    False -> {
      let q = Point(p.x + d.x, p.y + d.y)
      let left = Point({ d.x - d.y } / 2, { d.y + d.x } / 2)
      let right = Point({ d.x + d.y } / 2, { d.y - d.x } / 2)
      [
        Path(Line(p, q), level * 4, level * 4 + 4, depth - level),
        ..list.append(
          branch(q, left, level + 1, depth),
          branch(q, right, level + 1, depth),
        )
      ]
    }
  }
}
",
  ),
  #(
    "orbit_garden",
    "fn draw(shape_slider: Int) -> List(Path) {
  let petals = 5 + shape_slider / 12
  [
    Path(Color(Circle(Point(0, 0), 360), 5), 0, 24, 3),
    Path(Color(Polygon(Point(0, 0), 260, petals, shape_slider), 7), 4, 34, 5),
    Path(Color(Circle(Point(0, 0), 90 + shape_slider), 3), 12, 30, 8),
    ..list.append(stems(0, petals), satellites(0, petals, shape_slider))
  ]
}

fn stems(i: Int, n: Int) -> List(Path) {
  case i == n {
    True -> []
    False -> {
      let x = { i * 800 / { n - 1 } } - 400
      let bend = case i % 2 == 0 { True -> -140 False -> 140 }
      [
        Path(
          Color(Quadratic(Point(x, 430), Point(x + bend, 40), Point(x, -310)), i + 4),
          i * 3,
          i * 3 + 22,
          4,
        ),
        ..stems(i + 1, n)
      ]
    }
  }
}

fn satellites(i: Int, n: Int, slider: Int) -> List(Path) {
  case i == n {
    True -> []
    False -> {
      let x = { i * 720 / { n - 1 } } - 360
      let y = case i % 2 == 0 { True -> -360 False -> 350 }
      [
        Path(Color(Polygon(Point(x, y), 24 + slider / 4, 3 + i % 6, i * 25), i), 18 + i, 34 + i, 5),
        ..satellites(i + 1, n, slider)
      ]
    }
  }
}
",
  ),
]
