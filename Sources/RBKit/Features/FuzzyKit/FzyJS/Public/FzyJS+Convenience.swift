import Foundation

extension FzyJS {
  public static func normalizeQuery(_ query: String) -> String {
    query.split(whereSeparator: \.isWhitespace).joined(separator: " ")
  }

  public static func normalizedScore(_ query: String, _ candidate: String) -> Double {
    let normalized = normalizeQuery(query)
    guard !normalized.isEmpty, hasMatch(normalized, candidate) else {
      return SCORE_MIN
    }
    return score(normalized, candidate)
  }

  public static func normalizedRanges(_ query: String, _ candidate: String) -> [Range<String.Index>] {
    let normalized = normalizeQuery(query)
    guard !normalized.isEmpty, hasMatch(normalized, candidate) else {
      return []
    }
    return positions(normalized, candidate).map { position in
      position ..< candidate.index(after: position)
    }
  }

  /// Filters items matching `query` and returns them sorted by descending score.
  /// Pass `fzyJS.score` as `score` to use the cached `FzyJSService`.
  public static func filterAndRank<Element>(
    _ items: some Sequence<Element>,
    query: String,
    candidate: (Element) -> String,
    score: (String, String) -> Double = FzyJS.normalizedScore,
  ) -> [(element: Element, score: Double)] {
    let normalized = normalizeQuery(query)
    guard !normalized.isEmpty else { return [] }
    return items
      .compactMap { item -> (element: Element, score: Double)? in
        let itemScore = score(normalized, candidate(item))
        guard itemScore > SCORE_MIN else { return nil }
        return (item, itemScore)
      }
      .sorted { $0.score > $1.score }
  }
}
