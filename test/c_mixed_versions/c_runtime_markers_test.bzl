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

"""Analysis test for the C runtime markers that a program links."""

load("@bazel_skylib//lib:unittest.bzl", "analysistest", "asserts")

def _c_runtime_markers_impl(ctx):
    env = analysistest.begin(ctx)
    markers = [
        file.path
        for action in analysistest.target_actions(env)
        if action.mnemonic == "CppLink"
        for file in action.inputs.to_list()
        # An archive, or its object file with a linker such as lld. Windows also links a .def file.
        if "c_runtime_marker" in file.short_path and file.extension in ["lib", "lo", "o", "obj"]
    ]
    asserts.equals(env, ctx.attr.markers, len(markers), "markers: %s" % markers)
    return analysistest.end(env)

# Linking two fails, which an analysis test cannot check.
c_runtime_markers_test = analysistest.make(
    _c_runtime_markers_impl,
    attrs = {"markers": attr.int(mandatory = True)},
)
