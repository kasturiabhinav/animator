//// A quick smoke check for contributors extending the drawing language.
//// Run with: gleam run -m extension_check

import builtins
import drawing
import examples
import gleam/list
import parser
import render.{RenderPath}

pub fn main() -> Nil {
  // Every bundled example must remain valid at representative slider values,
  // including the extension showcase.
  list.each(examples.all, fn(example) {
    let #(_name, source) = example
    list.each([0, 50, 100], fn(slider) {
      let assert Ok(program) =
        parser.parse_program(source, builtins.global_frame())
      let assert Ok(paths) = drawing.try_draw(slider, program)
      list.each(paths, fn(path) {
        let RenderPath(points:, ..) = render.render_path(path, "#f2c66d")
        assert list.length(points) >= 2
      })
    })
  })

  // Palette indices intentionally wrap in both directions.
  assert render.palette_color(10) == render.palette_color(0)
  assert render.palette_color(-1) == render.palette_color(9)
}
