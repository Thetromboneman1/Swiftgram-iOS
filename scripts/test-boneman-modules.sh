#!/usr/bin/env bash
# Runs the XCTest suites of the Boneman modules that need no iOS code, on Linux or a Mac.
# Usage: scripts/test-boneman-modules.sh
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
package="$(mktemp -d)"
trap 'rm -rf "${package}"' EXIT

for module in BonemanTranslation BonemanPushEnvironment; do
    mkdir -p "${package}/Sources" "${package}/Tests"
    cp -R "${repo_root}/Swiftgram/${module}/Sources" "${package}/Sources/${module}"
    cp -R "${repo_root}/Swiftgram/${module}/Tests" "${package}/Tests/${module}Tests"
done
cat > "${package}/Package.swift" <<'SWIFT'
// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "BonemanModules",
    targets: ["BonemanTranslation", "BonemanPushEnvironment"].flatMap { name -> [Target] in
        [.target(name: name), .testTarget(name: name + "Tests", dependencies: [.init(stringLiteral: name)])]
    }
)
SWIFT

log="${package}/test.log"
swift test --package-path "${package}" 2>&1 | tee "${log}"

python3 - "${log}" "${repo_root}" <<'PY'
import pathlib
import re
import sys

text = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8", errors="replace")
root = pathlib.Path(sys.argv[2]) / "Swiftgram"
for module in ("BonemanTranslation", "BonemanPushEnvironment"):
    source = "\n".join(path.read_text(encoding="utf-8") for path in (root / module / "Tests").glob("*.swift"))
    classes = re.findall(r"class\s+(\w+)\s*:\s*XCTestCase", source)
    expected = len(re.findall(r"func\s+test\w*\s*\(", source))
    if not classes or not expected:
        raise SystemExit(f"{module} has no XCTest cases")
    executed = 0
    for name in classes:
        match = re.search(rf"Test Suite '{name}' passed.*?\n\s*Executed (\d+) tests?, with 0 failures", text)
        if match is None:
            raise SystemExit(f"{name} did not run and pass")
        executed += int(match.group(1))
    if executed != expected:
        raise SystemExit(f"{module} ran {executed} of {expected} tests")
    label = {"BonemanTranslation": "Boneman Translation", "BonemanPushEnvironment": "Boneman push environment"}[module]
    print(f"{label} XCTest execution confirmed: {executed} tests")
PY
