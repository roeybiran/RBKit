import AppKit
import Foundation

func makeCreditsAttributedString(from acknowledgements: [Acknowledgement]) -> NSAttributedString? {
  guard !acknowledgements.isEmpty else { return nil }

  let paragraphStyle = NSMutableParagraphStyle()
  paragraphStyle.alignment = .center
  paragraphStyle.paragraphSpacing = 6

  let fontSize: CGFloat = 12
  let result = NSMutableAttributedString(
    string: "Acknowledgments\n",
    attributes: [
      .font: NSFont.boldSystemFont(ofSize: fontSize),
      .foregroundColor: NSColor.labelColor,
      .paragraphStyle: paragraphStyle,
    ],
  )

  let baseAttributes: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: fontSize),
    .paragraphStyle: paragraphStyle,
  ]

  for (index, acknowledgement) in acknowledgements.enumerated() {
    var linkAttributes = baseAttributes
    linkAttributes[.link] = acknowledgement.url
    result.append(NSAttributedString(string: acknowledgement.name, attributes: linkAttributes))
    if index < acknowledgements.count - 1 {
      result.append(NSAttributedString(string: "\n", attributes: baseAttributes))
    }
  }

  return result
}
