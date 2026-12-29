// swift-tools-version:5.9
import PackageDescription
let package = Package(
    name: "MailXMac",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "MailXMac",
            path: "..",
            sources: [
                "ios/MailHub/Models.swift",
                "ios/MailHub/MIME.swift",
                "ios/MailHub/MailClients.swift",
                "ios/MailHub/Security.swift",
                "ios/MailHub/LocalTranslate.swift",
                "ios/MailHub/Store.swift",
                "macos/Sources/MailXMac"
            ]
        )
    ]
)
