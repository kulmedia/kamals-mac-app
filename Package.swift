// swift-tools-version: 6.0
import PackageDescription
let package = Package(name: "KamalsMacApp", platforms: [.macOS(.v14)], products: [.executable(name: "KamalsMacApp", targets: ["KamalsMacApp"])], targets: [.target(name: "MacHealthCore", linkerSettings: [.linkedFramework("IOKit"), .linkedLibrary("cups")]), .executableTarget(name: "KamalsMacApp", dependencies: ["MacHealthCore"], linkerSettings: [.linkedLibrary("sqlite3")])], swiftLanguageModes: [.v5])
