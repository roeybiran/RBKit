@MainActor
final class FzyJSService {

  // MARK: Lifecycle

  init(cacheLimit: Int = 50_000) {
    self.cacheLimit = cacheLimit
  }

  // MARK: Internal

  struct CacheKey: Hashable {
    let filter: String
    let candidate: String
  }

  var cacheKeys = [CacheKey]()

  func score(_ filter: String, _ candidate: String) -> Double? {
    let normalized = normalizeQuery(filter)
    guard !normalized.isEmpty else {
      return nil
    }

    let cacheKey = CacheKey(filter: normalized, candidate: candidate)
    if let cached = cache[cacheKey]?.score {
      return cached > FzyJS.SCORE_MIN ? cached : nil
    }

    let rawScore = FzyJS.hasMatch(normalized, candidate)
      ? FzyJS.score(normalized, candidate)
      : FzyJS.SCORE_MIN

    updateCache(for: cacheKey) { $0.score = rawScore }

    return rawScore > FzyJS.SCORE_MIN ? rawScore : nil
  }

  func ranges(_ filter: String, _ candidate: String) -> [Range<String.Index>] {
    let normalized = normalizeQuery(filter)
    guard !normalized.isEmpty else {
      return []
    }

    let cacheKey = CacheKey(filter: normalized, candidate: candidate)
    if let cached = cache[cacheKey]?.ranges {
      return cached
    }

    let ranges = FzyJS.hasMatch(normalized, candidate)
      ? FzyJS.positions(normalized, candidate).map { position in
        position ..< candidate.index(after: position)
      }
      : []

    updateCache(for: cacheKey) { $0.ranges = ranges }

    return ranges
  }

  // MARK: Private

  private struct Entry {
    var score: Double?
    var ranges: [Range<String.Index>]?
  }

  private let cacheLimit: Int
  private var cache = [CacheKey: Entry]()

  private func normalizeQuery(_ query: String) -> String {
    query.split(whereSeparator: \.isWhitespace).joined(separator: " ")
  }

  private func updateCache(for key: CacheKey, _ mutate: (inout Entry) -> Void) {
    let isCached = cache[key] != nil
    if cache.count >= cacheLimit, !isCached, let oldestCacheKey = cacheKeys.first {
      cache.removeValue(forKey: oldestCacheKey)
      cacheKeys.removeFirst()
    }
    var entry = cache[key] ?? Entry()
    mutate(&entry)
    cache[key] = entry
    if !isCached {
      cacheKeys.append(key)
    }
  }
}
