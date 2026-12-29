load("@build_bazel_rules_swift//swift:swift.bzl", "swift_library")
load("@build_bazel_rules_apple//apple:ios.bzl", "ios_unit_test")
load("@build_bazel_rules_apple//apple/testing/default_runner:ios_test_runner.bzl", "ios_test_runner")

swift_library(
    name = "BonemanPushEnvironment",
    module_name = "BonemanPushEnvironment",
    srcs = glob([
        "Sources/**/*.swift",
    ]),
    copts = [
        "-warnings-as-errors",
    ],
    visibility = [
        "//visibility:public",
    ],
)

swift_library(
    name = "BonemanPushEnvironmentTestsLib",
    testonly = True,
    srcs = glob([
        "Tests/**/*.swift",
    ]),
    deps = [
        ":BonemanPushEnvironment",
    ],
)

ios_test_runner(
    name = "BonemanPushEnvironmentTestRunner",
    device_type = "iPhone 17",
    os_version = "27.0",
)

ios_unit_test(
    name = "BonemanPushEnvironmentTests",
    minimum_os_version = "13.0",
    runner = ":BonemanPushEnvironmentTestRunner",
    deps = [
        ":BonemanPushEnvironmentTestsLib",
    ],
    visibility = [
        "//visibility:public",
    ],
)
