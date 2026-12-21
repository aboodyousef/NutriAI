/// One food item identified by an AI provider.
///
/// The provider is asked for identification and visible portion information
/// only. It is never asked to invent calories or macronutrient values.
class RecognizedFood {
  const RecognizedFood({
    required this.name,
    required this.confidence,
    this.quantity,
    this.unit,
    this.isAmbiguous = false,
    this.ambiguityReason,
  });

  /// Human-readable food name as returned by the provider.
  final String name;

  /// Provider confidence in the identification, from 0 to 1.
  final double confidence;

  /// Visible serving amount, when the provider can estimate one.
  final double? quantity;

  /// Visible serving unit, when the provider can estimate one.
  final String? unit;

  /// Whether the provider is unsure about the identity or the portion.
  final bool isAmbiguous;

  /// Short explanation of the uncertainty, when provided.
  final String? ambiguityReason;

  bool get hasServing => quantity != null && unit != null && unit!.isNotEmpty;
}
