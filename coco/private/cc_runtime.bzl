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

"""Internal C++ runtime rule implementation."""

load("@rules_cc//cc/common:cc_common.bzl", "cc_common")
load("@rules_cc//cc/common:cc_info.bzl", "CcInfo")
load("@rules_cc//cc/common:cc_shared_library_hint_info.bzl", "CcSharedLibraryHintInfo")
load("//coco/private:coco.bzl", "COCO_TOOLCHAIN_TYPE", "CocoCcTestRuntimeInfo", "TOOLCHAIN_ATTRIBUTES", "coco_toolchain_or_fail", "popili_version_unpin")

def runtime_owners(label, runtime, owners, reached):
    """Returns the owners a runtime rule claims for cc_shared_library.

    cc_shared_library links a library only when a target its aspect reaches owns it, and no two
    targets may own part of each other's libraries. The aspect follows attributes, so it does not
    reach what a runtime rule forwards from the toolchain. The rule therefore claims the libraries
    nothing else can reach, and depends on targets that reach the others.

    This holds for every rules_cc and Bazel version. From rules_cc 0.2.22 on Bazel 9.2 the aspect
    can follow toolchains as well, but only into toolchain rules that advertise ToolchainInfo,
    which coco_toolchain does not: older versions need these owners, and cc_shared_library fails
    when a runtime is both claimed here and reached through the toolchain.

    Args:
        label: The runtime rule's label.
        runtime: The label of the runtime it forwards.
        owners: The owner of each of that runtime's linker inputs.
        reached: The owners among them that ordinary dependencies of the rule reach.

    Returns:
        The owners to claim, at least one.
    """
    claimed = {owner: None for owner in owners if owner not in reached}
    if claimed:
        return claimed.keys()

    # The rule has one label in every configuration: owning that, a shared library with the
    # runtimes of two versions would take the second for the first and skip what it depends on.
    parts = [part for part in [runtime.repo_name, runtime.package, runtime.name] if part]
    return [label.same_package_label("%s.%s" % (label.name, "/".join(parts)))]

def _owners(cc_info):
    return [linker_input.owner for linker_input in cc_info.linking_context.linker_inputs.to_list()]

def runtime_providers(ctx, runtime, deps = []):
    """Returns the providers of a toolchain's runtime target, for a rule that forwards them.

    Args:
        ctx: The rule context.
        runtime: The toolchain's runtime target.
        deps: The rule's ordinary dependencies on what the runtime links.

    Returns:
        Its CcInfo and DefaultInfo, and a CcSharedLibraryHintInfo with `runtime_owners`.
    """
    owners = runtime_owners(
        ctx.label,
        runtime.label,
        _owners(runtime[CcInfo]),
        {owner: None for dep in deps for owner in _owners(dep[CcInfo])},
    )
    return [runtime[CcInfo], runtime[DefaultInfo], CcSharedLibraryHintInfo(owners = owners)]

def _coco_cc_runtime_impl(ctx):
    """Helper rule that provides the C++ runtime from the toolchain."""
    toolchain = coco_toolchain_or_fail(ctx)
    if not toolchain.cc_runtime:
        fail("C++ runtime not available. Did you enable cc=True in coco.toolchain()?")

    return runtime_providers(ctx, toolchain.cc_runtime, [ctx.attr._extra_deps])

coco_cc_runtime = rule(
    implementation = _coco_cc_runtime_impl,
    provides = [CcInfo],
    attrs = TOOLCHAIN_ATTRIBUTES | {
        "_extra_deps": attr.label(
            default = Label("@coco_toolchains//cc_runtime:extra_deps"),
            providers = [CcInfo],
            doc = "The extra deps registered for the runtimes rules_coco creates.",
        ),
    },
    toolchains = [COCO_TOOLCHAIN_TYPE],
    doc = """Internal helper rule that provides the C++ runtime from the Coco toolchain.

    This rule is not part of the public API and should not be used directly.
    Use `coco_cc_library` or `coco_cc_test_library` instead.
    """,
)

def _coco_cc_test_runtime_impl(ctx):
    toolchain = coco_toolchain_or_fail(ctx)
    runtime = toolchain.cc_test_runtime or toolchain.cc_runtime
    if not runtime:
        fail("C++ runtime not available. Did you enable cc=True in coco.toolchain()?")
    deps = [ctx.attr._cc_runtime, ctx.attr._gmock]
    return runtime_providers(ctx, runtime, deps) + [CocoCcTestRuntimeInfo(gmock = bool(toolchain.cc_test_runtime))]

coco_cc_test_runtime = rule(
    implementation = _coco_cc_test_runtime_impl,
    provides = [CcInfo],
    attrs = TOOLCHAIN_ATTRIBUTES | {
        "_cc_runtime": attr.label(
            default = Label("//coco:cc_runtime"),
            providers = [CcInfo],
            doc = "The plain runtime, which the test runtime links too.",
        ),
        "_gmock": attr.label(
            default = Label("@coco_toolchains//cc_runtime:gmock"),
            providers = [CcInfo],
            doc = "The GoogleMock library registered for the runtimes rules_coco creates.",
        ),
    },
    toolchains = [COCO_TOOLCHAIN_TYPE],
    doc = """Internal: what coco_cc_test_library links.

    The toolchain's `cc_test_runtime`: the C++ runtime, GoogleMock and the runtime's
    coco/gmock_helpers.h. Without one, the plain `cc_runtime`, which suffices for generated test
    code that is not mocks; the library's _coco_cc_pin fails when its packages generate mocks.
    """,
)

def _coco_cc_runtime_extra_deps_impl(ctx):
    return [
        cc_common.merge_cc_infos(cc_infos = [dep[CcInfo] for dep in ctx.attr.deps]),
        DefaultInfo(runfiles = ctx.runfiles().merge_all([dep[DefaultInfo].default_runfiles for dep in ctx.attr.deps])),
    ]

coco_cc_runtime_extra_deps = rule(
    implementation = _coco_cc_runtime_extra_deps_impl,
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
