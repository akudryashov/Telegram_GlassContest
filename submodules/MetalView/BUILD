load("@build_bazel_rules_swift//swift:swift.bzl", "swift_library")
load(
    "@build_bazel_rules_apple//apple:resources.bzl",
    "apple_resource_bundle",
    "apple_resource_group",
)
load("//build-system/bazel-utils:plist_fragment.bzl",
    "plist_fragment",
)

filegroup(
    name = "MetalViewUIResources",
    srcs = glob([
        "MetalResources/**/*.*",
    ]),
    visibility = ["//visibility:public"],
)

plist_fragment(
    name = "MetalViewUIBundleInfoPlist",
    extension = "plist",
    template =
    """
    <key>CFBundleIdentifier</key>
    <string>org.telegram.MetalViewUI</string>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleName</key>
    <string>MetalViewUI</string>
    """
)

apple_resource_bundle(
    name = "MetalViewUIBundle",
    infoplists = [
        ":MetalViewUIBundleInfoPlist",
    ],
    resources = [
        ":MetalViewUIResources",
    ],
)


swift_library(
    name = "MetalView",
    module_name = "MetalView",
    srcs = glob([
        "Sources/**/*.swift",
    ]),
    copts = [
        "-warnings-as-errors",
    ],
    data = [
        ":MetalViewUIBundle",
    ],
    visibility = [
        "//visibility:public",
    ],
)
