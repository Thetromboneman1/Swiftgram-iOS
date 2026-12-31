# Release validation record: 13.5.1 (1798673332)

Date: 2026-12-30

This build runs on the target iPhone 18 Pro, and push notifications work on it. No public source release or private binary release has been published. The translation, offline and network checks have not been repeated on 13.5.1.

## Build identity

| Field | Value |
| --- | --- |
| App version | `13.5.1` |
| Build number | `1798673332` |
| Bundle identifier | `com.boneman.swiftgram` |
| Boneman source commit | `4ae8192a98` (`boneman/main` at `0c141a9528` plus the push registration retry) |
| Swiftgram source | `ce4d535ae715c7c700b109d4f44d0cf528c10276` |
| Telegram reference | `4334a025cfdfcbf10ed5d98d5f07914797e7c19f` |
| Xcode | `27.3` (`27C47`) |
| Minimum iOS | `15.0`; Apple Translation requires iOS 18 or newer |
| Signing | Development signing, Team `B86H3B6X8P` |
| IPA SHA-256 | `6a0fce4a43c212d6680d9620486c90317ff40582b87b5e02f9760b11fe7509cf` |
| dSYM ZIP SHA-256 | `3a5b52a675169a80effae1839625799b72c4b3be484b34147ce5a9c846980942` |

The IPA (95,155,164 bytes) and dSYM ZIP (230,472,172 bytes) are private signing state and stay out of this repository. There is no `build-info.json`, because the build wrapper stopped before writing it. The dSYM ZIP was packed by hand from the build output. See [Verifier result](#verifier-result).

## Push notifications

Push on a development-signed Release build needs all three of these:

1. **Signing.** The main app is signed with `aps-environment=development`, and its profile grants the same value.
2. **Push environment.** `Swiftgram/BonemanPushEnvironment` reads that value from the embedded profile and tells Telegram the token belongs to Apple's sandbox push server. This came in with [PR #7](https://github.com/Thetromboneman1/Swiftgram-iOS/pull/7).
3. **Registration.** `RegisterNotificationToken.swift` waits for the network, times out after 15 seconds and retries. Before this, most failures were reported as success and never retried. This is [PR #8](https://github.com/Thetromboneman1/Swiftgram-iOS/pull/8).

The build uses the same signing certificate and the same seven profiles as the last 13.2.1 build on this phone.

## Verifier result

The build finished all 15,057 actions, then `scripts/verify-ipa.py` stopped the wrapper with:

```text
verify-ipa: com.boneman.swiftgram.Share: signed Team ID does not match
```

The Share extension is signed by the right team. It has its own entitlements file without the optional `com.apple.developer.team-identifier` key, and the verifier treated that key as the signing team.

The verifier now reads the team from the code signature of every bundle, and rejects the key only when it is present and wrong. The fixed verifier passes this IPA. It still rejects a Share extension with an ad hoc signature, one with the wrong team in its entitlements, and a phone missing from the profile.

## Evidence

| Gate | Result | Evidence |
| --- | --- | --- |
| Source | Pass | Clean commit; all 14 submodules match their recorded commits; 0 commits behind Swiftgram `master` |
| Module tests | Pass | `scripts/test-boneman-modules.sh`: 18 translation and 3 push environment tests |
| Release device build | Pass | `scripts/build-local.sh release-device`, about 60 minutes from an empty cache |
| Wrapper verification | Pass after a fix | Stopped at the Share extension during the build; the fixed verifier passes the same IPA |
| Signing | Pass | Strict deep signature check; app and six extensions checked for certificate, profile, target device, App Group and entitlements |
| Install | Pass | Installed over the previous build with `devicectl`; all 46 app preferences unchanged |
| Launch | Pass | Still running after 30 seconds, with no new crash report |
| Push notifications | Pass | Confirmed working by the device owner after opening the app |
| Push registration retry | Not tested | No automated test covers a failed or timed-out registration |
| Simulator and Debug device builds | Not run | |
| Apple Translation, offline use and network observation | Not repeated | Last evidence is from [12.9.2](RELEASE-12.9.2-1787248281.md) |

## Publication decision

Not approved for publication. The rows above that were not tested, run or repeated are still open gates in [RELEASE.md](RELEASE.md).
