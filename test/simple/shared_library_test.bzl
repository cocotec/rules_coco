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

"""Analysis test: a cc_shared_library links the Coco runtime and what the runtime depends on."""

load("@bazel_skylib//lib:unittest.bzl", "analysistest", "asserts")

def _shared_library_test_impl(ctx):
    env = analysistest.begin(ctx)
    links = [a for a in analysistest.target_actions(env) if a.mnemonic == "CppLink"]
    asserts.equals(env, 1, len(links), "CppLink actions")
    for action in links:
        # Checks the link's inputs, not its symbols: an archive member nothing in the library
        # calls is linked in from neither a missing nor a present runtime.
        inputs = [f.short_path for f in action.inputs.to_list() if f.extension in ["a", "lib", "lo"]]
        for expected in ctx.attr.expected_inputs:
            asserts.true(
                env,
                [i for i in inputs if expected in i],
                "the shared library does not link %s; it links:\n  %s" % (expected, "\n  ".join(inputs)),
            )
        for unexpected in ctx.attr.unexpected_inputs:
            asserts.equals(env, [], [i for i in inputs if unexpected in i], "the shared library links %s" % unexpected)
    return analysistest.end(env)

shared_library_test = analysistest.make(
    _shared_library_test_impl,
    attrs = {
        "expected_inputs": attr.string_list(
            mandatory = True,
            doc = "Substrings of the paths of the static libraries the link must have, one each.",
        ),
        "unexpected_inputs": attr.string_list(
            doc = "Substrings of the paths of static libraries the link may not have.",
        ),
    },
)
