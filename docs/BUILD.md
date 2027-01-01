# Build

The supported release path is `Make.py` plus Bazel. `scripts/build-local.sh` wraps that path, resolves Telegram API credentials through 1Password, redacts them from build output, and packages local artifacts. It does not use `xcodebuild archive`.

## Current Mac baseline

| Item | Audited value |
| --- | --- |
| macOS | 27.3 (26C62) |
| Architecture | Apple Silicon, arm64 |
| Xcode | 27.3 (27C47), with the Metal toolchain component |
| Active developer directory | `/Applications/Xcode.app/Contents/Developer` |
| iOS SDK | 27.3 |
| Swift | 6.4.4 |
| Python | 3.9.6 |
| Git | 2.55.0 |
| Bazel | Repository-pinned 9.2.0, downloaded and checksum-verified by `Make.py` |
| Free space at audit | 935 GiB |

This is the setup that built 13.5.1 (1798673332). `versions.json` pins Xcode 27.1; the doctor reports 27.3 as a newer same-major override, and the build wrapper passes `--overrideXcodeVersion`. That override is accepted only after the full build passes. Use the pinned version when parity with Swiftgram's tagged build is required.

A first build from an empty cache took about 60 minutes and left about 38 GB in the cache.

No Homebrew package was added for this fork during the environment audit. Existing installations of `gh`, `jq`, `actionlint`, `shellcheck`, `yamllint`, and `gitleaks` were reused.

## Prerequisites

- A recursive checkout with all recorded submodules initialized.
- Xcode and its command-line tools selected with `xcode-select`.
- The Metal toolchain for that Xcode. It is a separate download, and each Xcode update needs it again: `xcodebuild -downloadComponent MetalToolchain`.
- The two upstream refs that the wrapper records in `build-info.json`:

  ```bash
  git remote add swiftgram https://github.com/Swiftgram/Telegram-iOS.git
  git remote add telegram https://github.com/TelegramMessenger/Telegram-iOS.git
  git fetch --no-tags --filter=blob:none swiftgram master
  git fetch --no-tags --filter=blob:none telegram master
  ```

- `~/.local/bin/op-codex` with access to vault `Boneman` and item `Telegram API`.
- A valid Apple Development identity in the login Keychain.
- Your Apple team ID, passed with `--team-id` or `BONEMAN_TEAM_ID`, or saved once in the ignored file `.local/team-id`.
- An absolute signing directory outside the repository.
- At least 80 GiB free by default. Override the doctor threshold only when the actual Bazel cache and artifact plan justifies it.

Run the host-only checks first:

```bash
scripts/doctor.sh --host-only
```

## Credentials

The committed template contains 1Password references, not secret values:

```text
scripts/configuration.json.tpl
```

The build wrapper uses `~/.local/bin/op-codex inject` to resolve these verified item fields:

- `App api_id`
- `App api_hash`

The API ID and hash become Bazel compiler definitions and are embedded in the app binary, as required by Telegram's build. The resolved JSON is created in a mode-0600 temporary directory. The generated `variables.bzl` is written atomically with mode 0600. The wrapper refuses to run under shell tracing, never prints the resolved file, redacts both values from streamed build output, and removes the full generated configuration directories on normal or handled exit.

Cleanup is best effort. No process can run an exit trap after `SIGKILL`, sudden power loss, or a kernel panic. Treat the dedicated Bazel user root, disk cache, generated configuration directories, archives, signed IPAs, and dSYMs as private credential-bearing build state. Do not call plain `op`, copy the values into shell history, or place resolved configuration outside the guarded path.

## Signing input

Use this private layout:

```text
/absolute/private/swiftgram-signing/
└── profiles/
    ├── Telegram.mobileprovision
    ├── Share.mobileprovision
    ├── NotificationContent.mobileprovision
    ├── NotificationService.mobileprovision
    ├── Intents.mobileprovision
    ├── Widget.mobileprovision
    └── BroadcastUpload.mobileprovision
```

The profile filenames are conventional; the doctor validates decoded Team ID, application identifier, App Group, expiration, registered device, and required entitlements rather than trusting the filename.

| Target | Required application identifier |
| --- | --- |
| Main app | `<TEAM_ID>.com.boneman.swiftgram` |
| Share | `<TEAM_ID>.com.boneman.swiftgram.Share` |
| Notification content | `<TEAM_ID>.com.boneman.swiftgram.NotificationContent` |
| Notification service | `<TEAM_ID>.com.boneman.swiftgram.NotificationService` |
| Siri intents | `<TEAM_ID>.com.boneman.swiftgram.SiriIntents` |
| Widget | `<TEAM_ID>.com.boneman.swiftgram.Widget` |
| Broadcast upload | `<TEAM_ID>.com.boneman.swiftgram.BroadcastUpload` |

Every profile must use your Apple team, contain App Group `group.com.boneman.swiftgram`, include the target iPhone for development signing, and match an installed certificate with its private key. The main app profile also needs `aps-environment=development`. Keep exactly one matching profile per bundle identifier in the directory.

Do not commit, upload, or place this directory inside the checkout.

### Keeping push notifications working

A wrong profile or a missing code change can turn push off without any error. Before each build:

- Use the Apple Development certificate, not Apple Distribution, with the explicit `com.boneman.swiftgram` profiles. The wildcard profile has no push entitlement.
- After moving to a new iPhone, make new profiles that include it. The profiles made on 2026-12-16 cover the iPhone 18 Pro; the August 2026 set does not.
- Check that the source still has both push changes: `Swiftgram/BonemanPushEnvironment`, and the retry in `RegisterNotificationToken.swift`. A merge from Swiftgram can drop either one.
- After installing, open the app once so it registers for push again. Then lock the phone and have someone send a message. The notification should appear before the app is opened.

The current certificate expires on 2027-02-27, before the profiles do. A new certificate needs new profiles too.

## Commands

Set the signing directory and the target iPhone once. The device is its name, CoreDevice ID or hardware UDID from `xcrun devicectl list devices`. Keep the ID out of commits:

```bash
export SWIFTGRAM_SIGNING_DIR=/absolute/private/swiftgram-signing
export SWIFTGRAM_DEVICE="My iPhone"
```

Validate the full machine, secrets metadata, profiles, and target phone:

```bash
scripts/build-local.sh doctor \
  --signing-dir "$SWIFTGRAM_SIGNING_DIR" \
  --device "$SWIFTGRAM_DEVICE" \
  --require-device
```

Run the focused translation tests:

```bash
scripts/build-local.sh test \
  --test-target //Swiftgram/BonemanTranslation:BonemanTranslationTests
```

Build for the Apple Silicon simulator:

```bash
scripts/build-local.sh simulator \
  --build-number 1
```

Build a signed Debug IPA for the iPhone:

```bash
scripts/build-local.sh debug-device \
  --signing-dir "$SWIFTGRAM_SIGNING_DIR" \
  --device "$SWIFTGRAM_DEVICE" \
  --build-number 1
```

Build the release-optimized, development-signed IPA:

```bash
scripts/build-local.sh release-device \
  --signing-dir "$SWIFTGRAM_SIGNING_DIR" \
  --device "$SWIFTGRAM_DEVICE" \
  --build-number 1
```

The release command maps to `Make.py build --configuration=release_arm64 --lock`. It is a release-optimized build. Its distribution scope still comes from the supplied profiles. Development profiles produce an IPA that is valid only for registered devices.

Common overrides are available through flags or environment variables:

| Flag | Environment variable |
| --- | --- |
| `--signing-dir` | `SWIFTGRAM_SIGNING_DIR` |
| `--bundle-id` | `BONEMAN_BUNDLE_ID` |
| `--team-id` | `BONEMAN_TEAM_ID` |
| `--device` | `SWIFTGRAM_DEVICE` |
| `--build-number` | `SWIFTGRAM_BUILD_NUMBER` |
| `--test-target` | `SWIFTGRAM_TEST_TARGET` |
| `--output-dir` | `SWIFTGRAM_OUTPUT_DIR` |
| `--cache-root` | `SWIFTGRAM_CACHE_ROOT` |
| Memory guard | `SWIFTGRAM_MAX_PROCESS_MIB`, `SWIFTGRAM_MAX_BUILD_GROUP_MIB` |

The Watch app stays disabled. Its build path passes Telegram API credentials as Bazel arguments and is outside this personal IPA's signing scope.

## Caches and artifacts

The default dedicated cache root is under `~/Library/Caches/Swiftgram-Boneman`. Override it with `--cache-root` when testing a clean cache.

Every wrapped Bazel operation runs in its own process group through `scripts/run-with-memory-guard.py`. The defaults stop a single process above 12 GiB RSS or the complete build group above 32 GiB RSS. The guard sends `SIGTERM`, waits up to ten seconds, then uses `SIGKILL` only for that build process group. Adjust these limits only when measured builds prove the defaults are too low.

Local outputs use this structure:

```text
artifacts/
├── Swiftgram-Boneman-<version>-<build>.ipa
├── Swiftgram-Boneman-<version>-<build>.dSYMs.zip
├── checksums.txt
└── build-info.json
```

`build-info.json` contains source commits, selected PR references, tool versions, app metadata, and checksums. Its release fields include `app_version`, `build_number`, `bundle_identifier`, `swiftgram_source_commit`, `telegram_upstream_reference`, `boneman_customization_commit`, `sha256`, `dsym_sha256`, `signing_status`, and `release_eligible`. It must not contain credentials, provisioning contents, device identifiers, or signing secrets.

## Clean-checkout validation

Use a fresh worktree or clone at the release commit, then run:

```bash
git submodule update --init --recursive
scripts/doctor.sh --host-only
scripts/build-local.sh test
scripts/build-local.sh simulator
scripts/build-local.sh release-device \
  --signing-dir "$SWIFTGRAM_SIGNING_DIR" \
  --device "$SWIFTGRAM_DEVICE"
```

The release is not complete until the IPA and every embedded extension pass signature, entitlement, provisioning-profile, bundle-identifier, and checksum inspection. See [RELEASE.md](RELEASE.md).

## Credential rotation cleanup

If either Telegram API credential is exposed or rotated:

1. Stop the dedicated Bazel server with the repository-pinned binary and the dedicated `--output_user_root`, or let `build-local.sh` finish its shutdown.
2. Remove only `build-input/configuration-repository` and `build-input/configuration-repository-workdir` from this checkout.
3. Purge only the dedicated cache whose root contains `.boneman-swiftgram-cache` with the exact value `boneman-swiftgram-cache-v1`.
4. Remove old private IPA and dSYM assets locally and from the private release archive.
5. Rebuild from a clean checkout with the rotated 1Password values.

Never delete a broad cache, home directory, workspace root, or unsentinelled path.
