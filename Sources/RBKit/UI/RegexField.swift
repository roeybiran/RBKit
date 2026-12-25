import SwiftUI

public struct RegexField: View {

  // MARK: Lifecycle

  public init(pattern: Binding<String>, errorMessage: String?) {
    _pattern = pattern
    self.errorMessage = errorMessage
  }

  // MARK: Public

  @Binding public var pattern: String

  public let errorMessage: String?

  public var body: some View {
    HStack(spacing: 4) {
      Text("/")
        .font(.body.monospaced())
        .foregroundStyle(.tertiary)

      TextField("Pattern", text: $pattern)
        .labelsHidden()
        .textFieldStyle(.plain)
        .font(.body.monospaced())
        .autocorrectionDisabled()

      Text("/")
        .font(.body.monospaced())
        .foregroundStyle(.tertiary)

      if let errorMessage {
        Image(systemName: "xmark.circle.fill")
          .foregroundStyle(.red)
          .help(errorMessage)
      } else if !pattern.isEmpty {
        Image(systemName: "checkmark.circle.fill")
          .foregroundStyle(.green)
          .help("Valid regular expression")
      }
    }
    .padding(.horizontal, 6)
    .padding(.vertical, 3)
    .frame(minHeight: 24)
    .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 5))
    .overlay(
      RoundedRectangle(cornerRadius: 5)
        .stroke(
          errorMessage != nil ? Color.red.opacity(0.85) : Color(nsColor: .separatorColor),
          lineWidth: errorMessage != nil ? 1.5 : 1,
        )
    )
  }
}
