@MainActor
public final class FzyJSService {

  // MARK: Lifecycle

  public init(cacheLimit: Int = 50_000) {
    self.cacheLimit = cacheLimit
  }

  // MARK: Public

  public func score(_ filter: String, _ candidate: String) -> Double {
    let cacheKey = CacheKey(filter: filter, candidate: candidate)
    if let cached = cache[cacheKey]?.score {
      return cached
    }

    let score = Self.computeScore(filter, candidate)

    let isCached = cache[cacheKey] != nil
    if cache.count >= cacheLimit, !isCached, let oldestCacheKey = cacheKeys.first {
      cache.removeValue(forKey: oldestCacheKey)
      cacheKeys.removeFirst()
    }
    var entry = cache[cacheKey] ?? Entry()
    entry.score = score
    cache[cacheKey] = entry
    if !isCached {
      cacheKeys.append(cacheKey)
    }

    return score
  }

  public func ranges(_ filter: String, _ candidate: String) -> [Range<String.Index>] {
    let cacheKey = CacheKey(filter: filter, candidate: candidate)
    if let cached = cache[cacheKey]?.ranges {
      return cached
    }

    let ranges = Self.computeRanges(filter, candidate)

    let isCached = cache[cacheKey] != nil
    if cache.count >= cacheLimit, !isCached, let oldestCacheKey = cacheKeys.first {
      cache.removeValue(forKey: oldestCacheKey)
      cacheKeys.removeFirst()
    }
    var entry = cache[cacheKey] ?? Entry()
    entry.ranges = ranges
    cache[cacheKey] = entry
    if !isCached {
      cacheKeys.append(cacheKey)
    }

    return ranges
  }

  // MARK: Internal

  struct CacheKey: Hashable {
    let filter: String
    let candidate: String
  }

  var cacheKeys = [CacheKey]()

  // MARK: Private

  private struct Entry {
    var score: Double?
    var ranges: [Range<String.Index>]?
  }

  private static let outOfOrderTokenPenalty = 0.5

  private let cacheLimit: Int
  private var cache = [CacheKey: Entry]()

  private static func collapseWhitespace(_ string: String) -> String {
    string.split(whereSeparator: \.isWhitespace).joined(separator: " ")
  }

  private static func computeScore(_ filter: String, _ candidate: String) -> Double {
    let normalizedFilter = collapseWhitespace(filter)
    guard !normalizedFilter.isEmpty, !candidate.isEmpty else {
      return FzyJS.SCORE_MIN
    }

    if FzyJS.hasMatch(normalizedFilter, candidate) {
      return FzyJS.score(normalizedFilter, candidate)
    }

    let tokens = normalizedFilter.split(separator: " ").map(String.init)
    guard tokens.count > 1 else {
      return FzyJS.SCORE_MIN
    }

    var totalScore = 0.0
    for token in tokens {
      guard FzyJS.hasMatch(token, candidate) else {
        return FzyJS.SCORE_MIN
      }
      let tokenScore = FzyJS.score(token, candidate)
      guard tokenScore > FzyJS.SCORE_MIN else {
        return FzyJS.SCORE_MIN
      }
      if tokenScore == FzyJS.SCORE_MAX {
        totalScore += Double(token.count) + 1.0
      } else {
        totalScore += tokenScore
      }
    }

    return (totalScore / Double(tokens.count)) - outOfOrderTokenPenalty
  }

  private static func computeRanges(_ filter: String, _ candidate: String) -> [Range<String.Index>] {
    let normalizedFilter = collapseWhitespace(filter)
    guard !normalizedFilter.isEmpty, !candidate.isEmpty else {
      return []
    }

    if FzyJS.hasMatch(normalizedFilter, candidate) {
      return FzyJS.positions(normalizedFilter, candidate).map { position in
        position ..< candidate.index(after: position)
      }
    }

    let tokens = normalizedFilter.split(separator: " ").map(String.init)
    guard tokens.count > 1 else {
      return []
    }

    var matchedIndices = Set<String.Index>()
    for token in tokens {
      guard FzyJS.hasMatch(token, candidate) else {
        return []
      }
      matchedIndices.formUnion(FzyJS.positions(token, candidate))
    }

    return matchedIndices.sorted().map { position in
      position ..< candidate.index(after: position)
    }
  }
}
