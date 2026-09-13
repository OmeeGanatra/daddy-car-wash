/// Rendering for quantities held in basis points, where `10000` is `1.0`.
///
/// Both of these return a bare number. The symbol that goes beside it — the
/// `%`, the `x`, and any word after it — belongs to the app's string
/// catalogue, which is the only place a translator can reach. A model that
/// carries its own `%` collides with a template that has one, and the customer
/// reads `GST @18%%`; see DECISIONS.md D134.
///
/// Lives here rather than on `Quote` and `Booking` because both of them hold
/// the same two fields and render the same two lines, and the arithmetic is a
/// property of basis points rather than of either model.
abstract final class BasisPoints {
  /// A rate as a whole percentage: `1800` -> `"18"`.
  static String asPercent(int bps) => (bps / 100).toStringAsFixed(0);

  /// A multiplier to one decimal place: `15000` -> `"1.5"`.
  static String asMultiplier(int bps) => (bps / 10000).toStringAsFixed(1);
}
