# Copyright 2024 Cocotec Limited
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

"""Declares every Coco toolchain repository, plus the hub that dispatches between them.

Shared by WORKSPACE mode (`//coco/private:repositories.bzl`) and bzlmod
(`//coco:extensions.bzl`) so that both produce identical repository names and an
identical hub.

Nothing in this file may call `native.*`: `declare_coco_toolchains` runs inside a
module extension, where the native module is inaccessible. The WORKSPACE-only
bootstrap (`native.existing_rule`) and toolchain registration
(`native.register_toolchains`) therefore stay with the caller.
"""

load(
    ":common_repositories.bzl",
    "coco_c_local_runtime_repository",
    "coco_c_runtime_repository",
    "coco_cc_local_runtime_repository",
    "coco_cc_runtime_repository",
    "coco_fetch_license_repository",
    "coco_local_licenses_repository",
    "coco_preferences_repository",
)
load(":license_sources.bzl", "DEFAULT_LICENSE_SOURCE", "LICENSE_SOURCES", "LOCAL_LICENSE_SOURCES")
load(":platforms.bzl", "COCO_TOOLCHAIN_PLATFORMS", "platform_binary_ext", "platform_constraints")
load(
    ":toolchain_repositories.bzl",
    "coco_local_toolchain_repository",
    "coco_toolchain_repository",
)
load(
    ":version_resolution.bzl",
    "LOCAL_VERSION",
    "RESERVED_VERSIONS",
    "TOOLCHAIN_TYPE",
    "VERSION_FLAG",
    "license_protocol_version",
    "resolve_version_alias",
    "validate_minimum_version",
    "version_to_repo_suffix",
)

DEFAULT_HUB_NAME = "coco_toolchains"

LOCAL_TOOLCHAIN_REPO_NAME = "io_cocotec_coco_local"
LOCAL_CC_RUNTIME_REPO_NAME = "io_cocotec_coco_cc_runtime__local"
LOCAL_C_RUNTIME_REPO_NAME = "io_cocotec_coco_c_runtime__local"

# Template for generating toolchain declarations in the hub repository
_TOOLCHAIN_HUB_BUILD_TEMPLATE = """
toolchain(
    name = "{name}",
    exec_compatible_with = {exec_compatible_with},
    target_settings = {target_settings},
    toolchain = "{toolchain_label}",
    toolchain_type = "{toolchain_type}",
    visibility = ["//visibility:public"],
)
"""

# The host's constraints, as `@platforms` detects them. Evaluated when the hub's BUILD file is
# loaded rather than baked into it, so the hub's content does not depend on the host.
_HOST_CONSTRAINTS_LOAD = """load("@platforms//host:constraints.bzl", "HOST_CONSTRAINTS")
"""

# Template for generating version config_setting in the hub repository
_VERSION_CONFIG_SETTING_TEMPLATE = """
config_setting(
    name = "version_{config_name}",
    flag_values = {{
        "{version_flag}": "{version}",
    }},
    visibility = ["//visibility:public"],
)
"""

# Config setting for when no version is explicitly specified (empty string default)
_VERSION_DEFAULT_CONFIG_SETTING = """
config_setting(
    name = "version_default",
    flag_values = {{
        "{version_flag}": "",
    }},
    visibility = ["//visibility:public"],
)
""".format(version_flag = VERSION_FLAG)

_REGISTRY_LOAD = """load("@rules_coco//coco/private:version_registry.bzl", "coco_registered_versions", "coco_version_registry")
"""

_HOST_LOAD = """load("@rules_coco//coco/private:host.bzl", "unless_host")
"""

# Enables the toolchains of execution platforms other than the host's: only when the licence mode
# lets popili run remotely. The local modes run popili on this machine (`no-remote-exec`), which
# needs this machine's binary, whichever execution platform Bazel would otherwise pick first.
LICENSE_REMOTE_CAPABLE = "license_remote_capable"

# Matches when the licence mode that applies is `local_acquire` or `auto`: the toolchains then point at the
# licence acquired for their popili, which is only fetched, and so acquired, then.
LICENSE_LOCAL_ACQUIRE = "license_local_acquire"

# Matches when any of `conditions` does, natively (bazel_skylib's config_setting_group is not
# loadable here): the alias stands for the first matching condition, else for one that does not match.
_ANY_OF_TEMPLATE = """
alias(
    name = "{name}",
    actual = select({{
{branches}        "//conditions:default": "{fallback}",
    }}),
    visibility = ["//visibility:public"],
)
"""

_REGISTRY_TEMPLATE = """
coco_registered_versions(
    name = "registered_versions",
    build_setting_default = {versions},
    visibility = ["//visibility:public"],
)

coco_version_registry(
    name = "registry",
    license_source = {license_source},
    registered_versions = ":registered_versions",
    visibility = ["//visibility:public"],
)
"""

# What the extension registers when no module in the dependency graph declares
# coco.toolchain. rules_coco's own MODULE.bazel declares the same as a dev dependency, so it
# never reaches consumers, and developing rules_coco uses the configuration a consumer
# declaring nothing gets.
DEFAULT_TOOLCHAIN_VERSIONS = ["stable"]

def merge_toolchain_tags(modules):
    """Merges every module's coco.toolchain tags into one toolchain configuration.

    Every module declaring the tag contributes its versions and runtimes, in module order
    (root first), so a dependency can register the versions its own packages pin while the
    root's first version stays the default. The first non-empty licence setting wins. When no
    module declares the tag, the default applies: `stable` with the C and C++ runtimes.

    Args:
      modules: The extension's `ctx.modules`, or structs with `tags.toolchain`.

    Returns:
      A struct with `versions`, `c`, `cc`, `license_source`, `license_token` and
      `auth_token_path`, plus `declared`, False when no module declared the tag.
    """
    tags = [tag for mod in modules for tag in mod.tags.toolchain]
    if not tags:
        return struct(
            versions = DEFAULT_TOOLCHAIN_VERSIONS,
            c = True,
            cc = True,
            license_source = "",
            license_token = "",
            auth_token_path = "",
            declared = False,
        )

    versions = []
    c = False
    cc = False
    license_source = ""
    license_token = ""
    auth_token_path = ""
    for tag in tags:
        versions.extend(tag.versions)
        c = c or tag.c
        cc = cc or tag.cc
        license_source = license_source or tag.license_source
        license_token = license_token or tag.license_token
        auth_token_path = auth_token_path or tag.auth_token_path

    return struct(
        versions = versions,
        c = c,
        cc = cc,
        license_source = license_source,
        license_token = license_token,
        auth_token_path = auth_token_path,
        declared = True,
    )

def toolchain_repo_name(os, arch, version_suffix):
    """Returns the name of the repository holding one platform's popili distribution.

    Args:
      os: The toolchain OS ("osx", "linux" or "windows").
      arch: The toolchain CPU ("aarch64" or "x86_64").
      version_suffix: The mangled version, as returned by `version_to_repo_suffix`.

    Returns:
      The repository name.
    """
    return "io_cocotec_coco_%s_%s__%s" % (os, arch, version_suffix)

def cc_runtime_repo_name(version_suffix):
    """Returns the name of the C++ runtime repository for a mangled version.

    Args:
      version_suffix: The mangled version, as returned by `version_to_repo_suffix`.

    Returns:
      The repository name.
    """
    return "io_cocotec_coco_cc_runtime__%s" % version_suffix

def license_fetch_repo_name(version_suffix):
    """Returns the name of the repository acquiring the `local_acquire` licence for one popili version.

    Args:
      version_suffix: The mangled version, as returned by `version_to_repo_suffix`.

    Returns:
      The repository name.
    """
    return "io_cocotec_licensing_fetch__%s" % version_suffix

def c_runtime_repo_name(version_suffix):
    """Returns the name of the C runtime repository for a mangled version.

    Args:
      version_suffix: The mangled version, as returned by `version_to_repo_suffix`.

    Returns:
      The repository name.
    """
    return "io_cocotec_coco_c_runtime__%s" % version_suffix

def resolve_versions(raw_versions, resolve_version = resolve_version_alias):
    """Resolves, validates and deduplicates a list of requested Coco versions.

    Aliases are resolved first, so "stable" and the version it points at collapse to a
    single entry. Order is significant: the first version becomes the toolchain selected
    when `--@rules_coco//:version` is unset, so first-seen order is preserved.

    Args:
      raw_versions: The version strings as written by the user, possibly aliases.
      resolve_version: Callable mapping an alias to a concrete version, and any other
        string to itself. Defaults to `resolve_version_alias`; tests inject their own.

    Returns:
      A (versions, error) tuple. `versions` is empty when `error` is non-None.
    """
    versions = []
    seen = {}
    suffixes = {}

    for raw in raw_versions:
        resolved = resolve_version(raw)

        if resolved in RESERVED_VERSIONS:
            return [], (
                "Coco version %r is reserved and cannot be registered. " % raw +
                "%s name the hub's own config_settings. " % ", ".join([repr(v) for v in RESERVED_VERSIONS]) +
                "To register a popili distribution from the local filesystem, use the " +
                "local_popili argument of coco_repositories (WORKSPACE) or the " +
                "coco.local_toolchain tag (bzlmod)."
            )

        error = validate_minimum_version(resolved)
        if error:
            return [], error

        if resolved in seen:
            continue

        suffix = version_to_repo_suffix(resolved)
        if suffix in suffixes:
            return [], (
                "Coco versions %r and %r both mangle to the repository suffix %r, " % (suffixes[suffix], resolved, suffix) +
                "so they cannot be registered together."
            )

        suffixes[suffix] = resolved
        seen[resolved] = True
        versions.append(resolved)

    return versions, None

def toolchain_hub_entries(versions, has_local = False, hub_name = DEFAULT_HUB_NAME, license_source = ""):
    """Computes the full payload of the toolchain hub repository.

    One toolchain is declared per (platform, version), gated on that version's
    config_setting. Toolchains constrain only the exec platform: popili runs there, and the
    runtime it hands out is source, so any target platform can use it (cross-compiling
    included). The first version additionally gets a `__default` toolchain per
    platform, gated on the version flag being unset. A local toolchain, when present, is
    constrained to the host (its binaries only exist on the machine that staged them) and
    gated on `--@rules_coco//:version=local`; it never becomes the default, matching
    bzlmod. The downloaded toolchains are `host_gated`: those of other platforms than the
    host are also gated on a licence mode that lets popili run remotely.

    Args:
      versions: Resolved, validated, deduplicated versions in priority order.
      has_local: Whether a local popili distribution is also registered.
      hub_name: The name of the hub repository, which its config_settings are read from.
      license_source: The licence mode every toolchain defaults to, "" for none.

    Returns:
      A struct with `toolchain_names`, `toolchain_labels`, `exec_compatible_with`,
      `target_settings`, `host_gated`, `version_suffixes`, `has_local` and `license_source`
      fields, plus `registered_versions` (the versions followed by `local` when registered)
      for the registry targets. An
      `exec_compatible_with` value is a list of constraint labels, or for the local toolchain
      the `HOST_CONSTRAINTS` expression the hub's BUILD file loads.
    """
    toolchain_names = []
    toolchain_labels = {}
    exec_compatible_with = {}
    target_settings = {}
    host_gated = []
    version_suffixes = {}

    for version in versions:
        version_suffix = version_to_repo_suffix(version)
        version_suffixes[version] = version_suffix

        for (os, arch) in COCO_TOOLCHAIN_PLATFORMS:
            constraints = platform_constraints(os, arch)

            # Point directly at the toolchain implementation: the hub owns every
            # toolchain() declaration, so no per-platform proxy repository is needed.
            label = "@%s//:toolchain_impl" % toolchain_repo_name(os, arch, version_suffix)

            name = "%s_%s__%s" % (os, arch, version_suffix)
            toolchain_names.append(name)
            toolchain_labels[name] = label
            exec_compatible_with[name] = constraints
            target_settings[name] = ["@%s//:version_%s" % (hub_name, version_suffix)]
            host_gated.append(name)

            # The first version is what an unset version flag resolves to.
            if version == versions[0]:
                default_name = "%s_%s__default" % (os, arch)
                toolchain_names.append(default_name)
                toolchain_labels[default_name] = label
                exec_compatible_with[default_name] = constraints
                target_settings[default_name] = ["@%s//:version_default" % hub_name]
                host_gated.append(default_name)

    if has_local:
        version_suffixes[LOCAL_VERSION] = LOCAL_VERSION

        toolchain_names.append(LOCAL_VERSION)
        toolchain_labels[LOCAL_VERSION] = "@%s//:toolchain_impl" % LOCAL_TOOLCHAIN_REPO_NAME
        exec_compatible_with[LOCAL_VERSION] = "HOST_CONSTRAINTS"
        target_settings[LOCAL_VERSION] = ["@%s//:version_%s" % (hub_name, LOCAL_VERSION)]

    return struct(
        toolchain_names = toolchain_names,
        toolchain_labels = toolchain_labels,
        exec_compatible_with = exec_compatible_with,
        target_settings = target_settings,
        host_gated = host_gated,
        hub_name = hub_name,
        version_suffixes = version_suffixes,
        has_local = has_local,
        license_source = license_source,
        registered_versions = versions + ([LOCAL_VERSION] if has_local else []),
    )

def render_toolchain_hub_build(entries):
    """Renders the hub repository's BUILD file.

    The result uses only native rules, `@platforms` and rules_coco's own
    `version_registry.bzl` and `host.bzl`, which load nothing beyond `@platforms`, so the
    hub stays loadable before bazel_skylib has been fetched in WORKSPACE mode.

    Args:
      entries: A struct as returned by `toolchain_hub_entries`.

    Returns:
      The BUILD file content.
    """

    # Generate config_settings for all resolved versions plus default
    config_settings = _VERSION_DEFAULT_CONFIG_SETTING + "\n".join([
        _VERSION_CONFIG_SETTING_TEMPLATE.format(
            version = version,
            version_flag = VERSION_FLAG,
            config_name = version_suffix,
        )
        for version, version_suffix in entries.version_suffixes.items()
    ])

    # Generate BUILD file with all toolchain declarations
    toolchains = "\n".join([
        _TOOLCHAIN_HUB_BUILD_TEMPLATE.format(
            name = name,
            exec_compatible_with = entries.exec_compatible_with[name],
            target_settings = _render_target_settings(entries, name),
            toolchain_label = entries.toolchain_labels[name],
            toolchain_type = TOOLCHAIN_TYPE,
        )
        for name in entries.toolchain_names
    ])

    registry = _REGISTRY_TEMPLATE.format(
        license_source = repr(entries.license_source),
        versions = repr(entries.registered_versions),
    )

    prelude = (_HOST_CONSTRAINTS_LOAD if entries.has_local else "") + _HOST_LOAD + _REGISTRY_LOAD
    return prelude + config_settings + _render_license_settings(entries.license_source) + "\n" + toolchains + registry

def _render_target_settings(entries, name):
    """A toolchain's `target_settings` expression: a host-gated one's also hold off the host unless remote-capable."""
    if name not in entries.host_gated:
        return repr(entries.target_settings[name])
    return "%r + unless_host(%r, [%r])" % (
        entries.target_settings[name],
        entries.exec_compatible_with[name],
        "@%s//:%s" % (entries.hub_name, LICENSE_REMOTE_CAPABLE),
    )

def _render_license_settings(license_source):
    """Aliases matching the licence mode that applies, by kind of mode.

    That mode is the one the flag names, or when the flag is unset, the toolchains' default
    (`license_source`, else DEFAULT_LICENSE_SOURCE). `license_remote_capable` matches a mode that is
    not a local one, `license_local_acquire` matches `local_acquire` and `auto`.
    """
    default = license_source or DEFAULT_LICENSE_SOURCE
    return "".join([
        _render_any_mode(name, modes, default)
        for name, modes in [
            (LICENSE_REMOTE_CAPABLE, [mode for mode in LICENSE_SOURCES if mode not in LOCAL_LICENSE_SOURCES]),
            (LICENSE_LOCAL_ACQUIRE, ["auto", "local_acquire"]),
        ]
    ])

def _render_any_mode(name, modes, default):
    """An alias matching when the mode that applies is one of `modes`; `default` applies when the flag is unset."""
    conditions = ["@rules_coco//config/license_source:" + mode for mode in modes]
    if default in modes:
        conditions.append("@rules_coco//config/license_source:unset")
    return _ANY_OF_TEMPLATE.format(
        name = name,
        branches = "".join(['        "%s": "%s",\n' % (c, c) for c in conditions]),
        fallback = conditions[0],
    )

_RUNTIME_ALIAS_TEMPLATE = """
alias(
    name = "{name}",
    actual = select({branches}),
    visibility = ["//visibility:public"],
)
"""

_RUNTIMES = ["c_runtime", "cc_runtime", "cc_test_runtime"]

# One per version, as both rules_cc and the loader need two versions to have different names.
_RUNTIME_SHARED_TEMPLATE = """
cc_shared_library(
    name = "{name}",
    target_compatible_with = select({{
        "@platforms//os:windows": ["@platforms//:incompatible"],
        "//conditions:default": [],
    }}),
    deps = ["@rules_coco//coco:{runtime}"],
)
"""

def render_runtimes_build(entries, runtimes):
    """Renders the hub's `runtimes` package: the defaults of //coco:cc_runtime and friends, and the shared runtimes.

    Each runtime selects the version's runtime with the toolchains' config_settings, else
    //coco/private:missing_<runtime>, which fails.

    Args:
      entries: A struct as returned by `toolchain_hub_entries`.
      runtimes: Map of `c_runtime`, `cc_runtime` and `cc_test_runtime` to a map of version (or `local`) to
        its runtime's label.

    Returns:
      The BUILD file content.
    """
    versions = [v for v in entries.registered_versions if v != LOCAL_VERSION]
    aliases = []
    for name in _RUNTIMES:
        by_version = runtimes.get(name, {})
        branches = {}
        for version, version_suffix in entries.version_suffixes.items():
            if version in by_version:
                branches["//:version_%s" % version_suffix] = by_version[version]
        if versions and versions[0] in by_version:
            branches["//:version_default"] = by_version[versions[0]]
        branches["//conditions:default"] = "@rules_coco//coco/private:missing_%s" % name
        aliases.append(_RUNTIME_ALIAS_TEMPLATE.format(name = name, branches = repr(branches)))

    shared = []
    for name in ["c_runtime", "cc_runtime"]:
        branches = {
            "//:version_%s" % suffix: ":coco_%s_%s" % (name, suffix)
            for suffix in entries.version_suffixes.values()
        }
        if versions:
            branches["//:version_default"] = branches["//:version_%s" % entries.version_suffixes[versions[0]]]
        branches["//conditions:default"] = ":coco_%s" % name
        aliases.append(_RUNTIME_ALIAS_TEMPLATE.format(name = name + "_shared", branches = repr(branches)))
        shared += [
            _RUNTIME_SHARED_TEMPLATE.format(name = target[1:], runtime = name)
            for target in sorted({target: None for target in branches.values()})
        ]
    return 'load("@rules_cc//cc:defs.bzl", "cc_shared_library")\n' + "".join(aliases + shared)

def _coco_toolchain_hub_impl(repository_ctx):
    """Implementation of the coco toolchain hub repository rule."""
    repository_ctx.file("WORKSPACE.bazel", """workspace(name = "{}")""".format(
        repository_ctx.name,
    ))

    entries = toolchain_hub_entries(
        repository_ctx.attr.versions,
        has_local = repository_ctx.attr.has_local,
        hub_name = repository_ctx.attr.hub_name,
        license_source = repository_ctx.attr.license_source,
    )
    repository_ctx.file("BUILD.bazel", render_toolchain_hub_build(entries))
    repository_ctx.file("runtimes/BUILD.bazel", render_runtimes_build(entries, {
        "c_runtime": repository_ctx.attr.c_runtimes,
        "cc_runtime": repository_ctx.attr.cc_runtimes,
        "cc_test_runtime": repository_ctx.attr.cc_test_runtimes,
    }))

coco_toolchain_hub = repository_rule(
    doc = (
        "Generates a hub repository that aggregates all Coco toolchains. " +
        "This allows registering all toolchains with a single `:all` target."
    ),
    attrs = {
        "c_runtimes": attr.string_dict(doc = "Version to its C runtime."),
        "cc_runtimes": attr.string_dict(doc = "Version to its C++ runtime."),
        "cc_test_runtimes": attr.string_dict(doc = "Version to what its coco_cc_test_library links."),
        "has_local": attr.bool(
            doc = "Whether a local popili distribution is registered, as a host-only toolchain.",
            default = False,
        ),
        "hub_name": attr.string(
            doc = "The apparent name of this repository, which its config_settings are read from.",
            mandatory = True,
        ),
        "license_source": attr.string(
            doc = "The licence mode every toolchain defaults to, \"\" for none.",
            values = LICENSE_SOURCES + [""],
        ),
        "versions": attr.string_list(
            doc = "Resolved, deduplicated versions in priority order; the first is the default.",
            mandatory = True,
        ),
    },
    implementation = _coco_toolchain_hub_impl,
)

def declare_coco_toolchains(
        versions,
        c = False,
        cc = False,
        cc_runtime_extra_deps_by_version = {},
        cc_test_runtime_gmock = "",
        license_source = "",
        license_token = "",
        auth_token_path = "",
        local = None,
        hub_name = DEFAULT_HUB_NAME):
    """Declares every repository backing a set of Coco versions, plus the hub.

    Callers are responsible for registering `@<hub_name>//:all`; this function cannot do
    it itself because `native.register_toolchains` is unavailable inside a module
    extension.

    Args:
      versions: Resolved, validated, deduplicated versions in priority order, as
        returned by `resolve_versions`. May be empty when only `local` is registered.
      c: Whether to fetch the C runtime for each version.
      cc: Whether to fetch the C++ runtime for each version.
      cc_runtime_extra_deps_by_version: Map of version to extra cc_library labels to
        append to that version's C++ runtime deps. The `LOCAL_VERSION` key applies to
        the `local` C++ runtime.
      cc_test_runtime_gmock: Canonical label string of the GoogleMock library every C++ test
        runtime links, for coco_cc_test_library; empty for no test runtime.
      license_source: Default license source mode for every toolchain.
      license_token: Default license token for every toolchain.
      auth_token_path: Default auth token file path for every toolchain.
      local: None, or a struct with `popili`, `cc_runtime` and `c_runtime` path fields
        describing a popili distribution on the local filesystem, and the
        `license_protocol_version` its popili reads (0 if unknown).
      hub_name: The name of the hub repository to create.
    """
    coco_preferences_repository(name = "io_cocotec_coco_preferences")
    coco_local_licenses_repository(name = "io_cocotec_licensing_local")

    # Each version's runtimes, for the hub's runtimes package.
    runtimes = {name: {} for name in _RUNTIMES}

    def _cc_runtimes(version, repo):
        runtimes["cc_runtime"][version] = "@%s//:runtime" % repo
        runtimes["cc_test_runtime"][version] = "@%s//:test_runtime" % repo if cc_test_runtime_gmock else "@rules_coco//coco:cc_runtime"

    for version in versions:
        version_suffix = version_to_repo_suffix(version)

        # Acquires the licence with this version's own cocotec-licensing-server, so only the
        # versions a build uses are downloaded for it.
        coco_fetch_license_repository(
            name = license_fetch_repo_name(version_suffix),
            protocol_version = license_protocol_version(version),
            licensing_servers = {
                "%s_%s" % (os, arch): "@%s//:bin/cocotec-licensing-server%s" % (
                    toolchain_repo_name(os, arch, version_suffix),
                    platform_binary_ext(os),
                )
                for (os, arch) in COCO_TOOLCHAIN_PLATFORMS
            },
        )
        if cc:
            coco_cc_runtime_repository(
                name = cc_runtime_repo_name(version_suffix),
                version = version,
                extra_deps = cc_runtime_extra_deps_by_version.get(version, []),
                gmock = cc_test_runtime_gmock,
            )
            _cc_runtimes(version, cc_runtime_repo_name(version_suffix))
        if c:
            coco_c_runtime_repository(
                name = c_runtime_repo_name(version_suffix),
                version = version,
            )
            runtimes["c_runtime"][version] = "@%s//:runtime" % c_runtime_repo_name(version_suffix)
        for (os, arch) in COCO_TOOLCHAIN_PLATFORMS:
            coco_toolchain_repository(
                name = toolchain_repo_name(os, arch, version_suffix),
                arch = arch,
                os = os,
                version = version,
                license_source = license_source,
                license_token = license_token,
                auth_token_path = auth_token_path,
                hub_name = hub_name,
                local_acquire_licenses = "@%s//:licenses" % license_fetch_repo_name(version_suffix),
            )

    if local:
        local_suffix = version_to_repo_suffix(LOCAL_VERSION)
        coco_fetch_license_repository(
            name = license_fetch_repo_name(local_suffix),
            protocol_version = local.license_protocol_version or license_protocol_version(LOCAL_VERSION),
            popili = local.popili,
        )
        if local.cc_runtime:
            coco_cc_local_runtime_repository(
                name = LOCAL_CC_RUNTIME_REPO_NAME,
                path = local.cc_runtime,
                extra_deps = cc_runtime_extra_deps_by_version.get(LOCAL_VERSION, []),
                gmock = cc_test_runtime_gmock,
            )
            _cc_runtimes(LOCAL_VERSION, LOCAL_CC_RUNTIME_REPO_NAME)
        if local.c_runtime:
            coco_c_local_runtime_repository(
                name = LOCAL_C_RUNTIME_REPO_NAME,
                path = local.c_runtime,
            )
            runtimes["c_runtime"][LOCAL_VERSION] = "@%s//:runtime" % LOCAL_C_RUNTIME_REPO_NAME
        coco_local_toolchain_repository(
            name = LOCAL_TOOLCHAIN_REPO_NAME,
            path = local.popili,
            license_protocol_version = local.license_protocol_version,
            hub_name = hub_name,
            local_acquire_licenses = "@%s//:licenses" % license_fetch_repo_name(local_suffix),
            license_source = license_source,
            license_token = license_token,
            auth_token_path = auth_token_path,
        )

    coco_toolchain_hub(
        name = hub_name,
        c_runtimes = runtimes["c_runtime"],
        cc_runtimes = runtimes["cc_runtime"],
        cc_test_runtimes = runtimes["cc_test_runtime"],
        versions = versions,
        has_local = local != None,
        hub_name = hub_name,
        license_source = license_source,
    )
