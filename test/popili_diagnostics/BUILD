# Copyright 2026 Cocotec Limited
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

load("@bazel_skylib//rules:write_file.bzl", "write_file")
load("@rules_cc//cc:defs.bzl", "cc_toolchain")
load("@rules_coco//coco:cc.bzl", "coco_cc_library")
load("@rules_coco//coco:defs.bzl", "coco_generate", "coco_package", "coco_state_diagram", "coco_verify_test")
load("@rules_coco//coco:toolchain.bzl", "coco_toolchain")
load("//test/version_registry:root_versions.bzl", "ROOT_REGISTERED_VERSIONS")
load(":bare_coco_rule.bzl", "bare_coco_rule")
load(":diagnostics_test.bzl", "byo_version_set_test", "byo_version_test", "popili_diagnostics_tests", "unknown_version_test")
load(":stub_cc_toolchain.bzl", "stub_cc_toolchain_config")

coco_package(
    name = "base",
    srcs = glob(["src/**/*.coco"]),
    package = "Coco.toml",
)

coco_verify_test(
    name = "base_verify",
    package = ":base",
)

coco_generate(
    name = "base_cpp",
    language = "cpp",
    package = ":base",
)

coco_cc_library(
    name = "base_cc",
    generated_package = ":base_cpp",
    tags = ["manual"],
)

coco_state_diagram(
    name = "base_states",
    package = ":base",
)

# An execution platform no popili is published for; e2e/multi_version uses it too.
platform(
    name = "riscv64",
    constraint_values = [
        "@platforms//cpu:riscv64",
        "@platforms//os:linux",
    ],
)

# A C++ toolchain for any riscv64 platform, for analysing test rules built for one; passed with
# --extra_toolchains, also by e2e/local_toolchain.
stub_cc_toolchain_config(name = "stub_cc_toolchain_config")

filegroup(name = "empty")

cc_toolchain(
    name = "stub_cc_toolchain",
    all_files = ":empty",
    compiler_files = ":empty",
    dwp_files = ":empty",
    linker_files = ":empty",
    objcopy_files = ":empty",
    strip_files = ":empty",
    toolchain_config = ":stub_cc_toolchain_config",
)

toolchain(
    name = "riscv64_stub_cc_toolchain",
    target_compatible_with = ["@platforms//cpu:riscv64"],
    toolchain = ":stub_cc_toolchain",
    toolchain_type = "@bazel_tools//tools/cpp:toolchain_type",
    visibility = ["//visibility:public"],
)

popili_diagnostics_tests(
    name = "diagnostics",
    registered_versions = ROOT_REGISTERED_VERSIONS,
    targets = {
        # The library's ._gen, not the cc_library, which needs a C++ toolchain for riscv64 too.
        "cc_library": ":base_cc._gen",
        "diagram": ":base_states",
        "generate": ":base_cpp",
        "package": ":base",
        "verify_test": ":base_verify",
    },
    test_targets = ["verify_test"],
)

# A hand-written rule without TOOLCHAIN_ATTRIBUTES gets a simpler message rather than a crash.
bare_coco_rule(
    name = "bare",
    tags = ["manual"],
)

unknown_version_test(
    name = "bare_unknown_version",
    size = "small",
    expected = [
        "needs a Coco toolchain, but no toolchain of type @rules_coco//coco:toolchain_type resolved. " +
        "Only rules_coco's own rules choose the version with popili_version",
    ],
    target_under_test = ":bare",
)

# A bring-your-own toolchain of another version than the default; only analysed.
write_file(
    name = "byo_popili",
    out = "byo_popili.sh",
    content = [],
)

coco_toolchain(
    name = "byo",
    coco = ":byo_popili",
    popili_version = "1.5.7",
)

toolchain(
    name = "byo_toolchain",
    toolchain = ":byo",
    toolchain_type = "@rules_coco//coco:toolchain_type",
)

byo_version_test(
    name = "byo_version_test",
    size = "small",
    expected = [
        "would link the runtime of another popili than its bring-your-own coco_toolchain",
        "which is popili 1.5.7. Set --@rules_coco//:version=1.5.7.",
    ],
    target_under_test = ":base_cc._gen",
)

byo_version_set_test(
    name = "byo_version_set_test",
    size = "small",
    target_under_test = ":base_cc._gen",
)
