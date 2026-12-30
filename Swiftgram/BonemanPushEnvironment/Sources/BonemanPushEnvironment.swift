import Foundation

/// Which Apple push server this installation's device tokens belong to.
///
/// Apple decides that from the `aps-environment` the app was signed with, not from the build configuration: a Release
/// build signed for development gets sandbox tokens. Telegram must be told the same environment when a token is
/// registered, or it sends every notification to the server that does not know the token.
public enum BonemanPushEnvironment {
    /// True when this app's tokens belong to Apple's sandbox push server.
    public static let isSandbox: Bool = {
        #if DEBUG
        let isDebugBuild = true
        #else
        let isDebugBuild = false
        #endif
        let profile = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision").flatMap { try? Data(contentsOf: $0) }
        return BonemanPushEnvironment.usesSandbox(profile: profile, isDebugBuild: isDebugBuild)
    }()

    /// App Store builds and the simulator carry no provisioning profile; they keep the build configuration's answer.
    public static func usesSandbox(profile: Data?, isDebugBuild: Bool) -> Bool {
        guard let profile, let environment = self.apsEnvironment(profile: profile) else {
            return isDebugBuild
        }
        return environment == "development"
    }

    /// The `aps-environment` entitlement of a provisioning profile, a signed container around a plain XML plist.
    static func apsEnvironment(profile: Data) -> String? {
        guard let start = profile.range(of: Data("<?xml".utf8)),
              let end = profile.range(of: Data("</plist>".utf8), in: start.lowerBound ..< profile.endIndex),
              let plist = try? PropertyListSerialization.propertyList(from: Data(profile[start.lowerBound ..< end.upperBound]), format: nil),
              let entitlements = (plist as? [String: Any])?["Entitlements"] as? [String: Any] else {
            return nil
        }
        return entitlements["aps-environment"] as? String
    }
}
