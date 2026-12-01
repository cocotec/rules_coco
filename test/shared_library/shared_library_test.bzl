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

"""Analysis tests for test/shared_library."""

load("@bazel_skylib//lib:unittest.bzl", "analysistest", "asserts")
load("@rules_cc//cc/common:cc_shared_library_info.bzl", "CcSharedLibraryInfo")

# Windows DLLs export nothing unannotated, and neither the runtimes nor generated code are annotated.
NOT_ON_WINDOWS = select({
    "@platforms//os:windows": ["@platforms//:incompatible"],
    "//conditions:default": [],
})

# Makes Linux, like macOS, fail to link a shared library missing the runtime.
NO_UNDEFINED_SYMBOLS = select({
    "@platforms//os:linux": ["-Wl,-z,defs"],
    "//conditions:default": [],
})

def _links_impl(ctx):
    env = analysistest.begin(ctx)
    links = [a for a in analysistest.target_actions(env) if a.mnemonic == "CppLink"]
    asserts.equals(env, 1, len(links), "CppLink actions")
    for action in links:
        # Archives, or their object files with a linker such as lld.
        inputs = [f.short_path for f in action.inputs.to_list() if f.extension in ["a", "lib", "lo", "o"]]
        for expected in ctx.attr.expected:
            asserts.true(
                env,
                [i for i in inputs if expected in i],
                "the shared library does not link %s; it links:\n  %s" % (expected, "\n  ".join(inputs)),
            )
        for unexpected in ctx.attr.unexpected:
            asserts.equals(env, [], [i for i in inputs if unexpected in i], "the shared library links %s" % unexpected)
    return analysistest.end(env)

_LINKS_ATTRS = {
    "expected": attr.string_list(doc = "Substrings of archive or object file paths the link must have."),
    "unexpected": attr.string_list(doc = "Substrings of archive or object file paths the link must not have."),
}

links_test = analysistest.make(_links_impl, attrs = _LINKS_ATTRS)

links_at_1_5_7_test = analysistest.make(
    _links_impl,
    attrs = _LINKS_ATTRS,
    config_settings = {str(Label("//:version")): "1.5.7"},
)

def _file_name_impl(ctx):
    env = analysistest.begin(ctx)
    linker_input = analysistest.target_under_test(env)[CcSharedLibraryInfo].linker_input
    names = [library.dynamic_library.basename for library in linker_input.libraries if library.dynamic_library]
    asserts.true(env, [n for n in names if n.startswith(ctx.attr.expected + ".")], "expected %s.*, got %s" % (ctx.attr.expected, names))
    return analysistest.end(env)

file_name_test = analysistest.make(_file_name_impl, attrs = {"expected": attr.string(mandatory = True)})

links_with_runtime_flag_test = analysistest.make(
    _links_impl,
    attrs = _LINKS_ATTRS,
    config_settings = {str(Label("//coco:cc_runtime")): str(Label(":other_runtime"))},
)

def _fails_impl(ctx):
    env = analysistest.begin(ctx)
    for expected in ctx.attr.expected:
        asserts.expect_failure(env, expected)
    return analysistest.end(env)

# A test library compiling mocks, with a test runtime that is the plain runtime.
missing_gmock_test = analysistest.make(
    _fails_impl,
    attrs = {"expected": attr.string_list(mandatory = True)},
    config_settings = {str(Label("//coco:cc_test_runtime")): str(Label("//coco:cc_runtime"))},
    expect_failure = True,
)
