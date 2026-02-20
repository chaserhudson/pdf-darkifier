// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PDFDarkifier",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "PDFDarkifier", targets: ["PDFDarkifierApp"])
    ],
    targets: [
        .executableTarget(
            name: "PDFDarkifierApp",
            path: "Sources/PDFDarkifierApp"
        )
    ]
)
