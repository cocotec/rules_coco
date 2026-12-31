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

load("//coco/private:platforms.bzl", "COCO_TOOLCHAIN_PLATFORMS", "platform_constraints")

toolchain_type(
    name = "toolchain_type",
    visibility = ["//coco:__subpackages__"],
)

[
    toolchain(
        name = "%s_%s" % (os, arch),
        exec_compatible_with = platform_constraints(os, arch),
        toolchain = "@rules_coco_bin_%s_%s//:toolchain" % (os, arch),
        toolchain_type = ":toolchain_type",
    )
    for os, arch in COCO_TOOLCHAIN_PLATFORMS
]
