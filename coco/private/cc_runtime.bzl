# Copyright 2025 Cocotec Limited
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

"""Internal rules for the Coco runtimes."""

load("@rules_cc//cc/common:cc_common.bzl", "cc_common")
load("@rules_cc//cc/common:cc_info.bzl", "CcInfo")
load("@rules_cc//cc/common:cc_shared_library_info.bzl", "CcSharedLibraryInfo")
load("//coco/private:coco.bzl", "COCO_TOOLCHAIN_TYPE", "TOOLCHAIN_ATTRIBUTES", "coco_toolchain_or_fail", "popili_version_pin", "popili_version_unpin")
load(":version_resolution.bzl", "VERSION_FLAG")

def _coco_missing_runtime_impl(ctx):
    # Fails with rules_coco's diagnostics when no toolchain serves the version.
    toolchain = coco_toolchain_or_fail(ctx)
    fail("popili %s has no %s. Set %s = True on coco.toolchain (coco_repositories in WORKSPACE)." % (
        toolchain.popili_version,
        ctx.attr.runtime,
        "c" if ctx.attr.runtime == "c_runtime" else "cc",
    ))

coco_missing_runtime = rule(
    implementation = _coco_missing_runtime_impl,
    attrs = TOOLCHAIN_ATTRIBUTES | {"runtime": attr.string(mandatory = True)},
    toolchains = [COCO_TOOLCHAIN_TYPE],
    doc = "Internal: what a runtime flag resolves to for a version without that runtime. Always fails.",
)

def _coco_cc_runtime_extra_deps_impl(ctx):
    return [
        cc_common.merge_cc_infos(cc_infos = [dep[CcInfo] for dep in ctx.attr.deps]),
        DefaultInfo(runfiles = ctx.runfiles().merge_all([dep[DefaultInfo].default_runfiles for dep in ctx.attr.deps])),
    ]

coco_cc_runtime_extra_deps = rule(
    implementation = _coco_cc_runtime_extra_deps_impl,
    # For cc_shared_library, which walks only into rules that provide CcInfo.
    provides = [CcInfo],
    attrs = {
        "deps": attr.label_list(
            providers = [CcInfo],
            cfg = popili_version_unpin,
            doc = "The extra deps registered for the runtime, such as Boost.",
        ),
    },
    doc = """Internal: the C++ runtime's extra deps, analysed where unpinned targets are.

    A runtime pinned with `popili_version` is built in the pin's configuration, but popili does not
    affect its extra deps: built there too, they would be built once per pinned version, and a
    binary that also links them would get two copies.
    """,
)

_PINNED_FROM_SETTING = str(Label("//coco/private:pinned_from"))

def _per_runtime_version_impl(_settings, attr):
    return {VERSION_FLAG: attr.runtime_version, _PINNED_FROM_SETTING: []}

# Popili does not affect the marker, so the version flag can hold the runtime's version instead.
_per_runtime_version = transition(
    implementation = _per_runtime_version_impl,
    inputs = [],
    outputs = [VERSION_FLAG, _PINNED_FROM_SETTING],
)

coco_c_runtime_marker = rule(
    implementation = _coco_cc_runtime_extra_deps_impl,
    provides = [CcInfo],
    attrs = {
        "deps": attr.label_list(
            default = [Label("//coco/private:c_runtime_marker")],
            providers = [CcInfo],
            cfg = _per_runtime_version,
        ),
        "runtime_version": attr.string(mandatory = True),
    },
    doc = """Internal: makes linking incompatible C runtimes into one program fail.

    The marker is built once per runtime version, always defining the same symbol. So a program
    with two versions defines it twice.
    """,
)

def _runtime_shared_impl(ctx):
    shared = ctx.attr._shared
    return [shared[CcSharedLibraryInfo], shared[DefaultInfo], shared[OutputGroupInfo]]

def _runtime_shared_rule(runtime, language):
    return rule(
        implementation = _runtime_shared_impl,
        cfg = popili_version_pin,
        attrs = {
            "popili_version": attr.string(
                mandatory = True,
                doc = "A registered Popili version, such as `\"1.5.7\"` or `\"stable\"`.",
            ),
            "_shared": attr.label(default = Label("//coco:%s_shared" % runtime)),
        },
        provides = [CcSharedLibraryInfo],
        doc = ("The Coco %s runtime of `popili_version` as a shared library, for the `dynamic_deps` of shared libraries " +
               "with code of that version. `@rules_coco//coco:%s_shared` is the runtime of the build's version. " +
               "See [Shared libraries](../shared-libraries.md#popili-versions).") % (language, runtime),
    )

coco_c_runtime_shared = _runtime_shared_rule("c_runtime", "C")
coco_cc_runtime_shared = _runtime_shared_rule("cc_runtime", "C++")
