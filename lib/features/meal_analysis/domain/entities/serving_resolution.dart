/// How a serving was converted to grams.
enum ServingResolutionSource {
  /// The AI or user supplied grams directly.
  grams,

  /// A standard mass unit such as kilograms, ounces, or pounds.
  massUnit,

  /// A named USDA portion such as one piece or one cup.
  usdaPortion,

  /// The user supplied an explicit gram weight.
  userOverride,

  /// No reliable gram weight is available.
  unresolved,
}

/// Result of converting a serving to grams.
class ServingResolution {
  const ServingResolution({
    required this.grams,
    required this.source,
    this.isEstimated = false,
  });

  const ServingResolution.unresolved()
    : grams = null,
      source = ServingResolutionSource.unresolved,
      isEstimated = false;

  /// Resolved weight in grams, or `null` when conversion is not possible.
  final double? grams;

  final ServingResolutionSource source;

  /// Whether the gram weight came from an estimated named portion rather than
  /// a standard mass unit or an explicit user value.
  final bool isEstimated;

  bool get isResolved => grams != null;
}
