import AppKit
import Foundation
import SwiftUI

// MARK: - AboutView

struct AboutView: View {
  let appName: String
  let version: String
  let build: String
  let copyright: String
  let releaseYear: String
  let icon: NSImage

  var body: some View {
    HStack(alignment: .top) {
      Image(nsImage: icon)
      VStack(alignment: .leading, spacing: 10) {
        VStack(alignment: .leading) {
          Text(appName)
            .font(.largeTitle)
          Text("Supercharged Menu Bar Search")
            .font(.title2)
          Text("Version \(version) (\(build))")
            .font(.title3)
            .foregroundStyle(.secondary)
        }

        VStack(alignment: .leading) {
          Text("Acknowledgments").font(.headline)
          Text((try? AttributedString(markdown: "[Hello](foo)")) ?? "")
          Text((try? AttributedString(markdown: "[Hello](foo)")) ?? "")
          Text((try? AttributedString(markdown: "[Hello](foo)")) ?? "")
        }

        if !copyright.isEmpty {
          Text("Copyright © \(copyright) \(releaseYear)—\(Date.now.formatted(.dateTime.year()))")
            .font(.caption)
            .foregroundStyle(.secondary)
        }
      }
    }
    .padding()
  }
}

extension AboutView {
  init(bundle: Bundle = .main, releaseYear: String) {
    appName = .appName

    let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1"
    let build = bundle.object(forInfoDictionaryKey: kCFBundleVersionKey as String) as? String ?? "1"
    self.build = build
    self.version = version

    copyright = bundle.object(forInfoDictionaryKey: "NSHumanReadableCopyright") as? String ?? ""
    icon = NSImage(named: NSImage.applicationIconName) ?? .init(size: .init(width: 128, height: 128))
    self.releaseYear = releaseYear
  }
}

#Preview("About View") {
  AboutView(
    appName: "Finbar",
    version: "16.0",
    build: "30",
    copyright: "Finbar App",
    releaseYear: "2023",
    icon: NSImage(named: NSImage.applicationIconName)!,
  )
  .frame(width: 480, height: 270)
}
