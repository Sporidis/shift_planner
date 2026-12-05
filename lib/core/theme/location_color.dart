/// Which palette color a location uses.
///
/// Stored in the database by name (`locations.color_key`). The theme decides
/// what each color looks like, so the shades can differ per theme.
///
/// This file is pure Dart (no Flutter import), so domain models may use it.
enum LocationColor {
  blue,
  green,
  purple,
  amber,
  red,
  teal,
  pink,
  slate;

  /// Parses a database key. Unknown or missing keys fall back to [slate],
  /// so bad data never crashes the app.
  static LocationColor fromKey(String? key) =>
      LocationColor.values.asNameMap()[key] ?? LocationColor.slate;
}
