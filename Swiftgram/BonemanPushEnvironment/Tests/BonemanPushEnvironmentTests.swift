import Foundation
import XCTest
import BonemanPushEnvironment

final class BonemanPushEnvironmentTests: XCTestCase {
    private func profile(entitlements: [String: Any]) throws -> Data {
        let plist = try PropertyListSerialization.data(fromPropertyList: ["Entitlements": entitlements], format: .xml, options: 0)
        // A real profile is this plist inside a binary signature container.
        return Data([0x30, 0x82, 0x00, 0xff]) + plist + Data([0xa0, 0x82, 0x3c, 0x00])
    }

    func testReleaseBuildSignedForDevelopmentUsesSandbox() throws {
        let profile = try self.profile(entitlements: ["aps-environment": "development"])
        XCTAssertTrue(BonemanPushEnvironment.usesSandbox(profile: profile, isDebugBuild: false))
    }

    func testDebugBuildSignedForDistributionUsesProduction() throws {
        let profile = try self.profile(entitlements: ["aps-environment": "production"])
        XCTAssertFalse(BonemanPushEnvironment.usesSandbox(profile: profile, isDebugBuild: true))
    }

    func testMissingInformationKeepsTheBuildConfigurationsAnswer() throws {
        let withoutPush = try self.profile(entitlements: ["get-task-allow": true])
        for profile in [nil, Data(), Data("<?xml broken </plist>".utf8), withoutPush] {
            XCTAssertTrue(BonemanPushEnvironment.usesSandbox(profile: profile, isDebugBuild: true))
            XCTAssertFalse(BonemanPushEnvironment.usesSandbox(profile: profile, isDebugBuild: false))
        }
    }
}
