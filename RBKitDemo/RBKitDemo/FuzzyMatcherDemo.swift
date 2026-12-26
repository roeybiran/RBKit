import Dependencies
import Foundation
import RBKit
import SwiftUI

struct FuzzyMatcherDemo: View {

  // MARK: Internal

  struct Match: Identifiable {
    let candidate: String
    let score: Double
    let ranges: [Range<String.Index>]

    var id: String {
      candidate
    }
  }

  var body: some View {
    Section("Fuzzy Matcher") {
      TextField("Query", text: $query)
      List(matches) { match in
        LazyVStack(alignment: .leading) {
          Text(highlightedText(match.candidate, ranges: match.ranges)).lineLimit(1)
        }
      }
    }
    .onAppear {
      lines = Self.loadLines()
    }
    .task(id: query) {
      matches = await updateMatches(query: query, lines: lines)
    }
  }

  // MARK: Private

  @State private var query = ""
  @State private var lines = [String]()
  @State private var matches = [Match]()

  @Dependency(\.fzyJSServiceClient) private var fzyJSServiceClient

  private static func loadLines() -> [String] {
    guard
      let url = Bundle.main.url(forResource: "rails_files", withExtension: "txt"),
      let contents = try? String(contentsOf: url, encoding: .utf8)
    else {
      return []
    }

    return contents
      .split(separator: "\n", omittingEmptySubsequences: false)
      .map(String.init)
  }

  @concurrent
  private func updateMatches(query: String, lines: [String]) async -> [Match] {
    let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
    var matches = [Match]()
    matches.reserveCapacity(lines.count)

    if trimmedQuery.isEmpty {
      matches = Array(lines).map {
        Match(candidate: $0, score: 0, ranges: [])
      }
    } else {
      for candidate in lines {
        guard
          let score = await fzyJSServiceClient.score(filter: trimmedQuery.normalized(), candidate: candidate),
          score > 0
        else {
          continue
        }

        let ranges = await fzyJSServiceClient.ranges(filter: trimmedQuery.normalized(), candidate: candidate)
        matches.append(Match(candidate: candidate, score: score, ranges: ranges))
      }
      matches.sort { lhs, rhs in
        lhs.score > rhs.score
      }
    }
    return matches
  }

  private func highlightedText(_ string: String, ranges: [Range<String.Index>]) -> AttributedString {
    var attributed = AttributedString(string)
    attributed.font = .system(.body, design: .monospaced)

    for range in ranges {
      guard
        let attributedLowerBound = AttributedString.Index(range.lowerBound, within: attributed),
        let attributedUpperBound = AttributedString.Index(range.upperBound, within: attributed)
      else {
        continue
      }

      attributed[attributedLowerBound ..< attributedUpperBound].font = .system(.body, design: .monospaced).bold()
      attributed[attributedLowerBound ..< attributedUpperBound].foregroundColor = .blue
    }

    return attributed
  }

}
