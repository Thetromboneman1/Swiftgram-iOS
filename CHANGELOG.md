# Changelog

All notable Boneman-specific changes are recorded here. Swiftgram and Telegram keep their own upstream history.

## Unreleased

Base references:

- Swiftgram `ce4d535ae715c7c700b109d4f44d0cf528c10276` (13.5.1; previously `cf8b23beaaac4126a396337ac2d5be13f9f76b66`, 12.9.2)
- Telegram comparison `4334a025cfdfcbf10ed5d98d5f07914797e7c19f` (previously `6ad963e5b62d354da79040f388ae2b9132fb17b8`)

### Added

- `scripts/test-boneman-modules.sh` runs the translation and push environment tests without Xcode; CI uses it on Linux.
- Builds with Xcode 26.6 as well as 27.1. Without the iOS 27 SDK, screen sharing uses the broadcast extension, iPhone Duo uses its built-in corner sizes, and the debug SIM plan check does nothing.
- Apple `TranslationSession` translation for individual messages on iOS 18 and newer.
- Lazy whole-chat translation for eligible visible messages.
- Composer translation with an explicit inspect-and-replace step.
- Bounded, deduplicated whole-chat work queue and RAM cache, plus Apple-provenance translated attributes in backup-excluded Postbox.
- Bounded IDs-only ownership tracking so disable, target change, and eviction clear only Boneman Apple attributes.
- Focused policy, cache, normalization, queue, capacity, and cancellation tests.
- Secure 1Password-backed local build, doctor, IPA verification, and artifact scripts.
- A process-group memory guard for local Bazel builds, with bounded termination when a process exceeds the configured limit.
- Unsigned CI, upstream synchronization, Telegram monitoring, drift classification, and conservative Actions Dependabot configuration.
- Build, architecture, translation, privacy, synchronization, release, security, and troubleshooting documentation.

### Changed

- Boneman system translation is local-only and does not fall back to Telegram, Swiftgram's Google wrapper, or another translation API.
- Translation settings expose Apple's backend only where the required iOS 18 API is available.
- Merged Swiftgram 13.5.1, whose history was rewritten since 12.9.2, and carried the Boneman changes over. Swiftgram's new translation backend (`Swiftgram/SGTranslate`) falls back to Google when Apple Translation fails; this fork reports the failure instead.
- The app tells Telegram which Apple push server its tokens belong to from the `aps-environment` in its own provisioning profile. Release builds signed for development used to claim the production server, which does not know their sandbox tokens.
- Push token registration with Telegram waits for the network, times out after 15 seconds and retries timeouts, transport errors and server errors. Other failures now make the app ask Apple for a fresh token once, instead of being reported as success.
- The IPA verifier reads the signing team from the code signature instead of an optional entitlement, so it no longer rejects the correctly signed Share extension.
- Swiftgram updates flow through a clean tracking branch and review PR instead of modifying the maintained branch directly.

### Security

- Integrated selected DNS, drawing, localization-decoder, and animation-cache safety fixes after targeted upstream review.
- Kept Telegram credentials and credential-bearing generated configuration, dedicated Bazel caches, Apple profiles, signing keys, IPA files, and dSYMs out of source control and GitHub Actions.
- Added deep IPA signature, profile, entitlement, bundle, version, and checksum verification to the local release gate.

### Verification

Release status remains pending until the final combined source passes Bazel tests and compilation, the seven-target IPA is signed and verified, the app installs and launches on the target iPhone, and translation and offline behavior pass on the physical device.

Build 13.5.1 (1798673332) is installed on an iPhone 18 Pro with push notifications confirmed. Its open gates are in the [validation record](docs/RELEASE-13.5.1-1798673332.md).
