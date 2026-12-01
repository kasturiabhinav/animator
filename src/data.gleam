//// The persistent library of named drawings.

import examples
import gleam/dynamic/decode
import gleam/json
import gleam/list
import gleam/result

/// A named draw function in the user's library.
pub type Drawing {
  Drawing(name: String, source: String)
}

/// The complete state persisted in localStorage. Keeping the selected name in
/// the same value means a reload can restore both the library and open drawing.
pub type Library {
  Library(drawings: List(Drawing), selected: String)
}

const library_key = "animator-drawing-library"

// ── localStorage (data_ffi.mjs) ───────────────────────────────────────────────

/// The string stored in localStorage under key, or an Error if there isn't one.
@external(javascript, "./data_ffi.mjs", "storageGet")
pub fn storage_get(key: String) -> Result(String, Nil)

/// Store value in localStorage under key, replacing anything already there. If that
/// isn't possible, this logs the reason to the browser console.
@external(javascript, "./data_ffi.mjs", "storageSet")
pub fn storage_set(key: String, value: String) -> Nil

// ── The new-drawing prompt (data_ffi.mjs) ─────────────────────────────────────

/// Prompt the user to name a new drawing; "" (empty string) means they
/// cancelled or left it blank.
@external(javascript, "./data_ffi.mjs", "promptDrawingName")
pub fn prompt_drawing_name() -> String

// ── Library operations ────────────────────────────────────────────────────────

/// The example library used when this browser has no valid saved value.
pub fn default_library() -> Library {
  let drawings =
    list.map(examples.all, fn(entry) {
      let #(name, source) = entry
      Drawing(name:, source:)
    })

  case drawings {
    [first, ..] -> Library(drawings:, selected: first.name)
    [] -> Library(drawings: [], selected: "")
  }
}

/// Restore the saved library. A malformed or obsolete value is treated like a
/// first visit, so it can never prevent the application from loading.
pub fn load_library() -> Library {
  case storage_get(library_key) {
    Ok(saved) ->
      case json.parse(from: saved, using: library_decoder()) {
        Ok(library) -> normalize(library)
        Error(_) -> default_library()
      }
    Error(Nil) -> default_library()
  }
}

/// Save all drawing source, including the currently open name, as one JSON value.
pub fn save_library(library: Library) -> Nil {
  library
  |> library_json
  |> json.to_string
  |> storage_set(library_key, _)
}

/// Find a drawing's source by name.
pub fn source(library: Library, name: String) -> Result(String, Nil) {
  library.drawings
  |> list.find(fn(drawing) { drawing.name == name })
  |> result.map(fn(drawing) { drawing.source })
}

/// Replace the open drawing's source while preserving its name and list order.
pub fn update_source(library: Library, source: String) -> Library {
  Library(
    ..library,
    drawings: list.map(library.drawings, fn(drawing) {
      case drawing.name == library.selected {
        True -> Drawing(..drawing, source: source)
        False -> drawing
      }
    }),
  )
}

/// Select an existing drawing. Unknown names leave the library unchanged.
pub fn select(library: Library, name: String) -> Library {
  case source(library, name) {
    Ok(_) -> Library(..library, selected: name)
    Error(Nil) -> library
  }
}

/// Add and select a drawing. If the name already exists, select it without
/// overwriting its source.
pub fn add(library: Library, name: String, initial_source: String) -> Library {
  case source(library, name) {
    Ok(_) -> Library(..library, selected: name)
    Error(Nil) ->
      Library(
        drawings: list.append(library.drawings, [
          Drawing(name:, source: initial_source),
        ]),
        selected: name,
      )
  }
}

fn normalize(library: Library) -> Library {
  case library.drawings {
    [] -> default_library()
    [first, ..] ->
      case source(library, library.selected) {
        Ok(_) -> library
        Error(Nil) -> Library(..library, selected: first.name)
      }
  }
}

// ── JSON ──────────────────────────────────────────────────────────────────────

fn drawing_decoder() -> decode.Decoder(Drawing) {
  use name <- decode.field("name", decode.string)
  use source <- decode.field("source", decode.string)
  decode.success(Drawing(name:, source:))
}

fn library_decoder() -> decode.Decoder(Library) {
  use drawings <- decode.field("drawings", decode.list(drawing_decoder()))
  use selected <- decode.field("selected", decode.string)
  decode.success(Library(drawings:, selected:))
}

fn drawing_json(drawing: Drawing) -> json.Json {
  json.object([
    #("name", json.string(drawing.name)),
    #("source", json.string(drawing.source)),
  ])
}

fn library_json(library: Library) -> json.Json {
  json.object([
    #("selected", json.string(library.selected)),
    #("drawings", json.array(library.drawings, of: drawing_json)),
  ])
}
