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

package(default_visibility = ["//visibility:public"])

toolchain_type(name = "toolchain_type")

# The runtimes generated libraries link: by default, the build's version's, from the hub.
label_flag(
    name = "c_runtime",
    build_setting_default = "@coco_toolchains//runtimes:c_runtime",
)

label_flag(
    name = "cc_runtime",
    build_setting_default = "@coco_toolchains//runtimes:cc_runtime",
)

label_flag(
    name = "cc_test_runtime",
    build_setting_default = "@coco_toolchains//runtimes:cc_test_runtime",
)

# For programs with Coco code in several shared libraries; see docs/shared-libraries.md. Plain
# aliases: they link the runtimes above, so the flags already change them.
alias(
    name = "c_runtime_shared",
    actual = "@coco_toolchains//runtimes:c_runtime_shared",
)

alias(
    name = "cc_runtime_shared",
    actual = "@coco_toolchains//runtimes:cc_runtime_shared",
)

# Export key public Starlark files
exports_files([
    "c.bzl",
    "cc.bzl",
    "defs.bzl",
    "extensions.bzl",
    "repositories.bzl",
    "toolchain.bzl",
])

# Export all Starlark files for documentation generation and external consumption
filegroup(
    name = "bzl_srcs",
    srcs = glob(["*.bzl"]) + [
        "//coco/private:bzl_srcs",
    ],
)

# Starlark library targets for documentation generation
bzl_library(
    name = "defs",
    srcs = ["defs.bzl"],
    deps = [
        "//coco/private:coco_bzl",
        "//coco/private:diagram_bzl",
        "//coco/private:format_bzl",
        "//coco/private:license_sources_bzl",
    ],
)

bzl_library(
    name = "c",
    srcs = ["c.bzl"],
    deps = [
        "//coco/private:cc_library_bzl",
        "//coco/private:cc_runtime_bzl",
    ],
)

bzl_library(
    name = "cc",
    srcs = ["cc.bzl"],
    deps = [
        "//coco/private:cc_library_bzl",
        "//coco/private:cc_runtime_bzl",
    ],
)

bzl_library(
    name = "repositories",
    srcs = ["repositories.bzl"],
    deps = [
        "//coco/private:common_repositories_bzl",
        "//coco/private:repositories_bzl",
    ],
)

bzl_library(
    name = "toolchain",
    srcs = ["toolchain.bzl"],
    deps = [
        "//coco/private:licence_docs_bzl",
        "//coco/private:license_paths_bzl",
        "//coco/private:license_sources_bzl",
        "//coco/private:version_resolution_bzl",
    ],
)

bzl_library(
    name = "extensions",
    srcs = ["extensions.bzl"],
    deps = [
        "//coco/private:cc_runtime_deps_bzl",
        "//coco/private:licence_docs_bzl",
        "//coco/private:license_sources_bzl",
        "//coco/private:toolchain_hub_bzl",
    ],
)

# Unified public bzl_library for external rules to depend on
# This aggregates all public Starlark APIs
bzl_library(
    name = "bzl_lib",
    srcs = glob(["*.bzl"]),
    deps = [
        ":c",
        ":cc",
        ":defs",
        ":extensions",
        ":repositories",
        ":toolchain",
        "//coco/private:bzl_lib",
    ],
)
