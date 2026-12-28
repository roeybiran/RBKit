import SwiftUI

struct PermissionGuideView: View {
  let permission: Permission
  let appName: String
  let onGoBack: () -> Void

  var body: some View {
    VStack(spacing: .GUIDE_SPACING) {
      Image(systemName: permission.symbolName)
        .font(.system(size: .GUIDE_ICON_FONT_SIZE, weight: .medium))
        .foregroundStyle(.white)
        .frame(width: .GUIDE_ICON_SIZE, height: .GUIDE_ICON_SIZE)
        .background(
          RoundedRectangle(cornerRadius: .GUIDE_ICON_CORNER_RADIUS, style: .continuous)
            .fill(permission.accentColor.gradient)
        )

      Text("Please follow these steps:")
        .font(.title3.weight(.semibold))
        .multilineTextAlignment(.center)

      if permission.status == .partiallyGranted {
        HStack(alignment: .top, spacing: .GUIDE_BANNER_SPACING) {
          Image(systemName: "exclamationmark.triangle.fill")
            .foregroundStyle(.orange)
          Text("Access is currently limited to specific apps. Update \(appName) to control all apps.")
            .font(.callout)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.GUIDE_BANNER_PADDING)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
          RoundedRectangle(cornerRadius: .GUIDE_BANNER_CORNER_RADIUS, style: .continuous)
            .fill(Color.orange.opacity(0.14))
        )
      }

      VStack(alignment: .leading, spacing: .GUIDE_STEP_SPACING) {
        ForEach(Array(permission.guideSteps(appName: appName).enumerated()), id: \.offset) { index, step in
          HStack(alignment: .firstTextBaseline, spacing: .GUIDE_STEP_SPACING) {
            Text("\(index + 1).")
              .monospacedDigit()
              .foregroundStyle(.secondary)
            Text(step)
              .fixedSize(horizontal: false, vertical: true)
          }
          .font(.callout)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)

      HStack {
        Spacer()
        Button("Go Back", action: onGoBack)
      }
    }
    .padding(.GUIDE_PADDING)
    .frame(width: .GUIDE_WIDTH)
    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: .GUIDE_CORNER_RADIUS, style: .continuous))
    .overlay(
      RoundedRectangle(cornerRadius: .GUIDE_CORNER_RADIUS, style: .continuous)
        .strokeBorder(.white.opacity(0.15), lineWidth: .GUIDE_BORDER_WIDTH)
    )
  }
}

#Preview {
  PermissionGuideView(
    permission: .accessibility(reason: "For resizing and moving windows."),
    appName: "Finbar",
    onGoBack: { },
  )
  .padding()
}
