# Copyright 2019 Cocotec Limited
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

load("@bazel_skylib//:bzl_library.bzl", "bzl_library")
load("@bazel_skylib//rules:common_settings.bzl", "string_list_setting")
load("@rules_cc//cc:defs.bzl", "cc_library")
load(":cc_runtime.bzl", "coco_missing_runtime")
load(":tests.bzl", "coco_test_suite")

package(default_visibility = ["//coco:__pkg__"])

# The version --@rules_coco//:version had outside any pin; set only by the pin transition. See
# _PINNED_FROM_SETTING in coco.bzl.
string_list_setting(
    name = "pinned_from",
    build_setting_default = [],
    # Read through TOOLCHAIN_ATTRIBUTES, by rules in any package.
    visibility = ["//visibility:public"],
)

# The user's licences, for local_user. A flag so that tests can replace them.
label_flag(
    name = "local_licenses",
    build_setting_default = "@io_cocotec_licensing_local//:licenses",
    # Read through LICENSE_ATTRIBUTES, by rules in any package.
    visibility = ["//visibility:public"],
)

# Unit tests for coco.bzl functions
coco_test_suite(name = "coco_tests")

# Export all Starlark files for documentation generation and external consumption
filegroup(
    name = "bzl_srcs",
    srcs = glob(["*.bzl"]),
)

# Wrapper bzl_library for external dependencies that don't provide bzl_library targets
# This uses the bzl_srcs filegroup pattern from rules_rust
bzl_library(
    name = "bazel_tools_bzl_lib",
    srcs = ["@bazel_tools//tools:bzl_srcs"],
)

# @platforms//host:constraints.bzl and the generated @host_platform file it loads, as a filegroup.
bzl_library(
    name = "platforms_host_bzl_lib",
    srcs = ["@platforms//host:constraints_lib"],
)

# Starlark library targets for internal implementation files
bzl_library(
    name = "common_attrs_bzl",
    srcs = ["common_attrs.bzl"],
)

bzl_library(
    name = "license_paths_bzl",
    srcs = ["license_paths.bzl"],
)

bzl_library(
    name = "coco_bzl",
    srcs = ["coco.bzl"],
    deps = [
        ":common_attrs_bzl",
        ":host_bzl",
        ":license_paths_bzl",
        ":license_sources_bzl",
        ":platforms_bzl",
        ":platforms_host_bzl_lib",
        ":source_roots_bzl",
        ":version_registry_bzl",
        ":version_resolution_bzl",
        "@bazel_features//:features",
        "@bazel_skylib//lib:paths",
        "@bazel_skylib//lib:shell",
        "@bazel_skylib//rules:common_settings",
        "@rules_cc//cc:defs_bzl",
    ],
)

bzl_library(
    name = "repositories_bzl",
    srcs = ["repositories.bzl"],
    deps = [
        ":bazel_tools_bzl_lib",
        ":cc_runtime_deps_bzl",
        ":rules_coco_bin_bzl",
        ":toolchain_hub_bzl",
    ],
)

bzl_library(
    name = "rules_coco_bin_bzl",
    srcs = ["rules_coco_bin.bzl"],
    deps = [
        ":platforms_bzl",
        "//:version_bzl",
    ],
)

bzl_library(
    name = "toolchain_repositories_bzl",
    srcs = ["toolchain_repositories.bzl"],
    deps = [
        ":common_repositories_bzl",
        ":platforms_bzl",
        ":version_resolution_bzl",
    ],
)

bzl_library(
    name = "toolchain_hub_bzl",
    srcs = ["toolchain_hub.bzl"],
    deps = [
        ":common_repositories_bzl",
        ":license_sources_bzl",
        ":platforms_bzl",
        ":toolchain_repositories_bzl",
        ":version_resolution_bzl",
    ],
)

bzl_library(
    name = "common_repositories_bzl",
    srcs = ["common_repositories.bzl"],
    deps = [
        ":known_shas_bzl",
        ":platforms_bzl",
        ":version_resolution_bzl",
    ],
)

bzl_library(
    name = "license_versions_bzl",
    srcs = ["license_versions.bzl"],
)

bzl_library(
    name = "cc_runtime_deps_bzl",
    srcs = ["cc_runtime_deps.bzl"],
    deps = [":version_resolution_bzl"],
)

bzl_library(
    name = "source_roots_bzl",
    srcs = ["source_roots.bzl"],
    deps = ["@bazel_skylib//lib:paths"],
)

bzl_library(
    name = "known_shas_bzl",
    srcs = ["known_shas.bzl"],
)

bzl_library(
    name = "platforms_bzl",
    srcs = ["platforms.bzl"],
)

bzl_library(
    name = "version_aliases_bzl",
    srcs = ["version_aliases.bzl"],
)

bzl_library(
    name = "version_resolution_bzl",
    srcs = ["version_resolution.bzl"],
    deps = [
        ":license_versions_bzl",
        ":version_aliases_bzl",
    ],
)

bzl_library(
    name = "version_registry_bzl",
    srcs = ["version_registry.bzl"],
)

bzl_library(
    name = "licence_docs_bzl",
    srcs = ["licence_docs.bzl"],
)

bzl_library(
    name = "license_sources_bzl",
    srcs = ["license_sources.bzl"],
)

bzl_library(
    name = "host_bzl",
    srcs = ["host.bzl"],
    deps = [
        ":platforms_bzl",
        ":platforms_host_bzl_lib",
    ],
)

bzl_library(
    name = "cc_runtime_bzl",
    srcs = ["cc_runtime.bzl"],
    deps = [
        ":coco_bzl",
        "@rules_cc//cc:defs_bzl",
        "@rules_cc//cc/common:cc_shared_library_info_bzl",
    ],
)

bzl_library(
    name = "cc_library_bzl",
    srcs = ["cc_library.bzl"],
    deps = [
        ":coco_bzl",
        ":common_attrs_bzl",
        "@rules_cc//cc:defs_bzl",
    ],
)

bzl_library(
    name = "format_bzl",
    srcs = ["format.bzl"],
    deps = [
        ":coco_bzl",
        ":common_attrs_bzl",
    ],
)

bzl_library(
    name = "diagram_bzl",
    srcs = ["diagram.bzl"],
    deps = [
        ":coco_bzl",
        "@bazel_skylib//rules:common_settings",
    ],
)

# Unified bzl_library aggregating all private implementation
# Visibility restricted to //coco package only
bzl_library(
    name = "bzl_lib",
    srcs = glob(["*.bzl"]),
    deps = [
        ":bazel_tools_bzl_lib",
        ":cc_library_bzl",
        ":cc_runtime_deps_bzl",
        ":coco_bzl",
        ":common_attrs_bzl",
        ":common_repositories_bzl",
        ":diagram_bzl",
        ":format_bzl",
        ":known_shas_bzl",
        ":licence_docs_bzl",
        ":license_versions_bzl",
        ":platforms_bzl",
        ":repositories_bzl",
        ":rules_coco_bin_bzl",
        ":source_roots_bzl",
        ":toolchain_hub_bzl",
        ":toolchain_repositories_bzl",
        ":version_aliases_bzl",
        ":version_registry_bzl",
        ":version_resolution_bzl",
    ],
)

[
    coco_missing_runtime(
        name = "missing_" + runtime,
        runtime = runtime,
        tags = ["manual"],
        visibility = ["//visibility:public"],
    )
    for runtime in [
        "c_runtime",
        "cc_runtime",
        "cc_test_runtime",
    ]
]

# Every C runtime links this, through coco_c_runtime_marker.
cc_library(
    name = "c_runtime_marker",
    srcs = ["c_runtime_marker.c"],
    # For shared libraries that each contain a runtime.
    tags = ["LINKABLE_MORE_THAN_ONCE"],
    visibility = ["//visibility:public"],
    alwayslink = True,
)
