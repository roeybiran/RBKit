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

  public static func roundedRank(for score: Double) -> Double {
    score == SCORE_MAX ? SCORE_MAX : round(score * 100) / 100
  }
}
