import '../entities/usda_food.dart';

/// A scored USDA candidate.
class FoodMatchCandidate {
  const FoodMatchCandidate({required this.food, required this.score});

  final UsdaFoodSummary food;
  final double score;
}

/// Result of matching one recognized name against USDA candidates.
class FoodMatchResult {
  const FoodMatchResult({
    required this.candidates,
    this.best,
    this.confidence,
    this.isAmbiguous = false,
  });

  final List<FoodMatchCandidate> candidates;
  final UsdaFoodSummary? best;
  final double? confidence;

  /// Whether the best candidate is weak or nearly tied with another candidate.
  final bool isAmbiguous;

  bool get hasBest => best != null;
}

class _ScoredCandidate {
  const _ScoredCandidate({
    required this.food,
    required this.score,
    required this.hasExtraIdentityWords,
    required this.index,
  });

  final UsdaFoodSummary food;
  final double score;
  final bool hasExtraIdentityWords;
  final int index;
}

/// Scores USDA search candidates against an AI-recognized food name.
///
/// The matcher is deliberately conservative. A low score, a near tie, or a
/// candidate whose core identity contains extra descriptive words is surfaced
/// as ambiguous so the user can choose rather than accepting a wrong food
/// automatically.
class FoodMatcher {
  const FoodMatcher();

  /// A match must clear this score before it can be applied automatically.
  static const double autoMatchThreshold = 0.75;

  static const double _tieTolerance = 0.05;
  static const double _identityExtraPenalty = 0.12;
  static const double _qualifierExtraPenalty = 0.04;
  static const double _headMismatchPenalty = 0.25;
  static const double _foundationBonus = 0.03;
  static const double _brandedPenalty = 0.05;
  static const double _exactBonus = 0.12;
  static const double _sameTokenBonus = 0.08;

  FoodMatchResult match(
    String recognizedName,
    List<UsdaFoodSummary> candidates,
  ) {
    if (candidates.isEmpty) {
      return const FoodMatchResult(candidates: <FoodMatchCandidate>[]);
    }

    final queryTokens = _tokens(recognizedName);
    final query = queryTokens.join(' ');
    final querySet = queryTokens.toSet();
    final scored = <_ScoredCandidate>[];

    for (var index = 0; index < candidates.length; index++) {
      final candidate = candidates[index];
      final candidateTokens = _tokens(candidate.description);
      final coreTokens = _tokens(_identitySegment(candidate.description));
      scored.add(
        _ScoredCandidate(
          food: candidate,
          score: _score(
            query: query,
            queryTokens: queryTokens,
            querySet: querySet,
            candidateTokens: candidateTokens,
            coreTokens: coreTokens,
            dataType: candidate.dataType,
          ),
          hasExtraIdentityWords: _hasExtraIdentityWords(
            querySet: querySet,
            coreTokens: coreTokens,
          ),
          index: index,
        ),
      );
    }

    scored.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : a.index.compareTo(b.index);
    });

    final best = scored.first;
    final second = scored.length > 1 ? scored[1] : null;
    final tied =
        second != null && (best.score - second.score).abs() < _tieTolerance;
    final weak = best.score < autoMatchThreshold;

    return FoodMatchResult(
      candidates: List<FoodMatchCandidate>.unmodifiable(
        scored
            .map(
              (entry) =>
                  FoodMatchCandidate(food: entry.food, score: entry.score),
            )
            .toList(growable: false),
      ),
      best: best.score <= 0 ? null : best.food,
      confidence: best.score <= 0 ? null : best.score,
      // A generic query must not be auto-answered by a candidate whose core
      // identity adds descriptive words, such as a prepared food.
      isAmbiguous:
          best.score > 0 && (tied || weak || best.hasExtraIdentityWords),
    );
  }

  double _score({
    required String query,
    required List<String> queryTokens,
    required Set<String> querySet,
    required List<String> candidateTokens,
    required List<String> coreTokens,
    required String? dataType,
  }) {
    if (queryTokens.isEmpty || candidateTokens.isEmpty) {
      return 0;
    }

    final candidateSet = candidateTokens.toSet();
    final matches = querySet.intersection(candidateSet).length;
    if (matches == 0) {
      return 0;
    }

    final coverage = matches / queryTokens.length;
    final precision = matches / candidateTokens.length;
    final f1 = (precision + coverage) == 0
        ? 0.0
        : 2 * precision * coverage / (precision + coverage);

    final coreSet = coreTokens.toSet();
    final extraIdentity = coreSet.difference(querySet).length;
    final extraQualifier =
        (candidateSet.difference(querySet).length - extraIdentity).clamp(
          0,
          candidateTokens.length,
        );
    final headMatches =
        coreTokens.isNotEmpty && querySet.contains(coreTokens.last);

    final candidateText = candidateTokens.join(' ');
    final sameTokens =
        querySet.length == candidateSet.length &&
        querySet.containsAll(candidateSet);

    var raw = (0.5 * coverage) + (0.5 * f1);
    // Words that change the food itself cost much more than a trailing
    // preparation qualifier such as "cooked" after a comma.
    raw -= _identityExtraPenalty * extraIdentity;
    raw -= _qualifierExtraPenalty * extraQualifier;
    if (!headMatches) {
      raw -= _headMismatchPenalty;
    }
    if (candidateText == query) {
      raw += _exactBonus;
    } else if (sameTokens) {
      raw += _sameTokenBonus;
    }
    raw += _sourceAdjustment(dataType);

    return raw.clamp(0.0, 1.0).toDouble();
  }

  /// Source is only a small tie-breaker: a better food identity must still
  /// win even when it comes from a branded record.
  double _sourceAdjustment(String? dataType) {
    final normalized = dataType?.trim().toLowerCase() ?? '';
    if (normalized == 'foundation' || normalized == 'sr legacy') {
      return _foundationBonus;
    }
    if (normalized == 'branded') {
      return -_brandedPenalty;
    }
    return 0;
  }

  /// Prep descriptors after a comma are not part of the food's core identity.
  String _identitySegment(String description) {
    final comma = description.indexOf(',');
    return comma < 0 ? description : description.substring(0, comma);
  }

  bool _hasExtraIdentityWords({
    required Set<String> querySet,
    required List<String> coreTokens,
  }) {
    if (coreTokens.isEmpty) {
      return false;
    }

    final extra = coreTokens.toSet().difference(querySet);
    if (extra.isEmpty) {
      return false;
    }

    // "Rice, cooked" keeps its head noun and stays eligible; a candidate whose
    // head noun is not in the query (for example a prepared food) does not.
    return !querySet.contains(coreTokens.last);
  }

  List<String> _tokens(String value) {
    final normalized = value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (normalized.isEmpty) {
      return const <String>[];
    }

    const stopWords = <String>{
      'a',
      'an',
      'and',
      'for',
      'in',
      'of',
      'on',
      'or',
      'the',
      'with',
    };

    return <String>[
      for (final token in normalized.split(' '))
        if (token.isNotEmpty &&
            token.length > 1 &&
            !stopWords.contains(token) &&
            int.tryParse(token) == null)
          token,
    ];
  }
}
