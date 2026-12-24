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

# Programs that link C code of several popili versions.

load("@bazel_skylib//rules:build_test.bzl", "build_test")
load("@rules_cc//cc:defs.bzl", "cc_binary", "cc_shared_library")
load("@rules_coco//coco:c.bzl", "coco_c_library")
load("@rules_coco//coco:defs.bzl", "coco_generate")
load("//test/shared_library:shared_library_test.bzl", "NOT_ON_WINDOWS")
load(":c_runtime_markers_test.bzl", "c_runtime_markers_test")

# The tests of two versions name releases, not aliases, as which runtimes those get changes.
_VERSIONS = {
    "1_5_7": "1.5.7",
    "1_5_8": "1.5.8",
    "stable": "stable",
    "testing": "testing",
    "unpinned": None,
}

[
    coco_generate(
        name = "c_" + name,
        language = "c",
        package = "//test/c_basic:c_basic_test",
        popili_version = version,
        tags = ["manual"],
    )
    for name, version in _VERSIONS.items()
]

[
    coco_c_library(
        name = "lib_" + name,
        generated_package = ":c_" + name,
        popili_version = version,
        tags = ["manual"],
    )
    for name, version in _VERSIONS.items()
]

cc_binary(
    name = "compatible",
    srcs = ["main.c"],
    tags = ["manual"],
    deps = [
        ":lib_1_5_7",
        ":lib_1_5_8",
    ],
)

build_test(
    name = "compatible_test",
    targets = [":compatible"],
)

c_runtime_markers_test(
    name = "compatible_markers_test",
    size = "small",
    markers = 1,
    target_under_test = ":compatible",
)

# One version, pinned and not.
cc_binary(
    name = "pinned_to_default",
    srcs = ["main.c"],
    tags = ["manual"],
    deps = [
        ":lib_stable",
        ":lib_unpinned",
    ],
)

build_test(
    name = "pinned_to_default_test",
    targets = [":pinned_to_default"],
)

c_runtime_markers_test(
    name = "pinned_to_default_markers_test",
    size = "small",
    markers = 1,
    target_under_test = ":pinned_to_default",
)

# Each shared library contains its own version's runtime.
[
    cc_shared_library(
        name = "shared_" + name,
        tags = ["manual"],
        deps = [":lib_" + name],
    )
    for name in [
        "1_5_7",
        "1_5_8",
    ]
]

cc_binary(
    name = "compatible_shared",
    srcs = ["main.c"],
    dynamic_deps = [
        ":shared_1_5_7",
        ":shared_1_5_8",
    ],
    tags = ["manual"],
)

build_test(
    name = "compatible_shared_test",
    target_compatible_with = NOT_ON_WINDOWS,
    targets = [":compatible_shared"],
)

# Fails to link.
cc_binary(
    name = "incompatible",
    srcs = ["main.c"],
    tags = ["manual"],
    deps = [
        ":lib_1_5_7",
        ":lib_testing",
    ],
)

c_runtime_markers_test(
    name = "incompatible_markers_test",
    size = "small",
    markers = 2,
    target_under_test = ":incompatible",
)
