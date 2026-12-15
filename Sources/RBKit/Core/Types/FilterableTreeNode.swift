import Foundation
import OrderedCollections

// MARK: - FilterableTreeNode

public protocol FilterableTreeNode: Identifiable where ID: Hashable {
  associatedtype Children: RangeReplaceableCollection = [Self] where Children.Element == Self

  var children: Children { get set }
  var fuzzyRank: Double { get set }
}

// MARK: - FilterResult

/// https://github.com/microsoft/vscode/blob/dead67fe6ac8d786558c1fd83ee6d0f7a43ec269/src/vs/base/browser/ui/tree/indexTreeModel.ts#L589
/// 1. If a non-leaf item matches, include it and the entire hierarchy beneath.
/// 1.1. The item should be collapsed (unless it has matching descendants).
/// 2. If a leaf item matches, include every ancestor (without its siblings, unless they match too).
/// 2.1. Each ancestor should be expanded.
public struct FilterResult<Node: FilterableTreeNode, Items: RangeReplaceableCollection>
  where Items.Element == Node
{
  public var items = Items()
  public var bestMatch: Node?
  public var matchingParents: OrderedSet<Node.ID> = []
}

public func filterTreeNode<Items: RangeReplaceableCollection>(
  items: Items,
  score: (Items.Element) -> Double?,
) -> FilterResult<Items.Element, Items>
  where Items.Element: FilterableTreeNode
{
  typealias Node = Items.Element

  var matchingParents = OrderedSet<Node.ID>()
  var bestMatch: (Node, Double)?
  var ancestors = [Node.ID]()

  func filter<CurrentItems: RangeReplaceableCollection>(
    items: CurrentItems,
    parentMatches: Bool = false,
  ) -> CurrentItems
    where CurrentItems.Element == Node
  {
    var filteredItems = CurrentItems()

    for item in items {
      let itemScore = score(item)
      let itemMatches = itemScore != nil

      if itemMatches {
        matchingParents.formUnion(ancestors)
      }

      ancestors.append(item.id)
      let filteredChildren = filter(
        items: item.children,
        parentMatches: itemMatches || parentMatches,
      )
      ancestors.removeLast()

      if itemMatches || parentMatches || !filteredChildren.isEmpty {
        var resultItem = item
        resultItem.children = filteredChildren

        if let itemScore {
          resultItem.fuzzyRank = itemScore
          if bestMatch.map({ itemScore > $0.1 }) ?? true {
            bestMatch = (resultItem, itemScore)
          }
        }

        filteredItems.append(resultItem)
      }
    }

    return filteredItems
  }

  let filteredItems = filter(items: items)
  return FilterResult(
    items: filteredItems,
    bestMatch: bestMatch?.0,
    matchingParents: matchingParents,
  )
}
