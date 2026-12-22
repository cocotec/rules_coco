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

load("@rules_coco//coco:defs.bzl", "coco_generate", "coco_package", "coco_verify_test")
load("//test/version_registry:root_versions.bzl", "OLDER_VERSION")
load(":pinning_test.bzl", "popili_pinning_tests")

# The root registers `stable` and `testing`, so //test/simple pins its coco_generate and its
# libraries to the alias `stable`, which the transitions have to resolve for anything to build.
# Which popili each public rule runs with a pin is asserted per rule by e2e/multi_version, which
# has two versions to choose between; here only what needs the root's registration is checked, and
# the pin of rules defined with popili_rule.

# Pinned to a version nobody registered; reached only by the analysis tests. In this package, so
# that forced into the configuration of //test/simple:base_cpp it does not write that target's files.
coco_generate(
    name = "unregistered_cpp",
    language = "cpp",
    package = "//test/simple:base",
    popili_version = "1.99.0",
    tags = ["manual"],
)

# A package listing only a registered version other than the default, so the default is a version
# it does not list; built on its own, it is typechecked with the version it lists. A consumer that
# runs popili on it, and a package without a list or a typecheck of its own depending on it, are
# analysed only, by the analysis tests.
coco_package(
    name = "listing",
    srcs = glob(["listing/src/**/*.coco"]),
    package = "listing/Coco.toml",
    popili_versions = [OLDER_VERSION],
    typecheck = True,
)

coco_verify_test(
    name = "listing_verify",
    package = ":listing",
    tags = ["manual"],
)

coco_package(
    name = "dependent",
    srcs = ["src/Dependent.coco"],
    package = "Coco.toml",
    tags = ["manual"],
    deps = [":listing"],
)

popili_pinning_tests(
    name = "pinning",
    # A library's pin is read off its ._gen target, whose CcInfo carries the runtime.
    alias_pinned = {
        "cc_library": "//test/simple:base_cc._gen",
        "generate": "//test/simple:base_cpp",
        "popili_rule_action": "//test/simple:base_component_diagram",
        "popili_rule_binary": "//test/simple:base_typecheck_binary",
    },
    custom_rule = "//test/simple:base_typecheck",
    dependent_package = ":dependent",
    listing_package = ":listing",
    listing_package_consumer = ":listing_verify",
    unregistered = ":unregistered_cpp",
)
