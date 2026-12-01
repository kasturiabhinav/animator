// Gleam's intentionally small standard library does not expose trigonometric
// functions. Keep this FFI tiny and deterministic: all geometry remains in
// geometry.gleam, while JavaScript supplies only the two scalar operations.
export const sin = Math.sin;
export const cos = Math.cos;
