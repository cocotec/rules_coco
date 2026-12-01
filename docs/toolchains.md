# Custom toolchains

By default rules_coco downloads Popili and its runtimes for every registered version. This page covers the two
alternatives: a Popili distribution on the local filesystem, and a toolchain you build or fetch yourself.

## Using a local toolchain

To point at a Popili toolchain on the local filesystem instead of a download add
[`coco.local_toolchain`](reference/extensions.md#coco.local_toolchain) to `MODULE.bazel`:

```starlark
coco = use_extension("@rules_coco//coco:extensions.bzl", "coco")
coco.local_toolchain(
    popili = "/path/to/popili-dist",      # holds the popili + cocotec-licensing-server binaries
    cc_runtime = "/path/to/cpp-runtime",  # optional: holds the `coco/` subtree
    # c_runtime = "/path/to/c-runtime",   # optional: holds the `coco_c/` subtree
)
```

Each path (absolute, or workspace-relative) mirrors the **extracted release archive layout** — i.e. the contents of
`popili_<os>_<arch>.zip`, `coco-cpp-runtime.zip`, and `coco-c-runtime.zip` respectively. To use it, run with
`bazel build --@rules_coco//:version=local //...`. To select it with `--config=local_popili`, add to `.bazelrc`:

```
build:local_popili --@rules_coco//:version=local
```

The local toolchain is registered alongside the versions from [`coco.toolchain`](reference/extensions.md#coco.toolchain)
(or the default `stable`), and never becomes the default. Targets use those versions unless
[`--@rules_coco//:version=local`](flags.md#version) selects the local one, so the same build can switch between them.

The local Popili runs only on the host. If no registered execution platform is the host, for example under remote
execution, add `--extra_execution_platforms=@platforms//host`. On Bazel 9, which runs a test on an execution platform
matching the test's target platform, [`coco_verify_test`](reference/defs.md#coco_verify_test) and
[`coco_fmt_test`](reference/defs.md#coco_fmt_test) also need `--platforms=@platforms//host`. rules_coco fails with a
message naming the missing flag.

`coco.local_toolchain` is allowed only in the root module, and at most once.

Under the [local licence modes](licensing.md#licence-modes), set
[`license_protocol_version`](reference/extensions.md#coco.local_toolchain-license_protocol_version) when your Popili
does not read the newest licence protocol version, e.g. `license_protocol_version = 6` for Popili 1.5.x.

For `WORKSPACE` mode use
[`coco_local_repositories(path=..., cc_runtime_path=..., c_runtime_path=...)`](reference/repositories.md#coco_local_repositories),
with `license_protocol_version=...` when needed (see above). It registers only the local toolchain, which is selected by
`--@rules_coco//:version=local` and never becomes the default. So a build that does not set the flag fails, saying that
no default Popili version is registered.

In `WORKSPACE`, to register a local distribution _alongside_ downloaded releases, pass it to
[`coco_repositories`](reference/repositories.md#coco_repositories) instead, and switch between them with the version
flag:

```starlark
coco_repositories(
    cc = True,
    versions = ["1.5.1"],
    local_popili = "/path/to/popili-dist",
    local_cc_runtime = "/path/to/cpp-runtime",
    # local_license_protocol_version = 6,  # as license_protocol_version above
)
```

See [`e2e/local_toolchain`](../e2e/local_toolchain).

## Bring your own toolchain

To use a Popili obtained from other Bazel rules, register your own
[`coco_toolchain`](reference/toolchain.md#coco_toolchain) and skip rules_coco's toolchain downloads entirely. With
bzlmod you don't need the `coco` extension at all, because rules_coco's own module sets up the repositories its rules
read. With `WORKSPACE`, still call [`coco_repositories`](reference/repositories.md#coco_repositories), which creates
those repositories, and register your toolchain before it. In `MODULE.bazel` you just need

```starlark
register_toolchains("//tools:my_popili_tc")
```

```starlark
# tools/BUILD.bazel
load("@rules_coco//coco:toolchain.bzl", "coco_toolchain")

coco_toolchain(
    name = "my_popili",
    coco = "//path/to:popili",
    popili_version = "1.5.8",  # required: the version of that popili, not an alias
    # For local_acquire licensing: the licence @my_licence acquires (see below), only under that mode.
    local_acquire_licenses = select({
        "@rules_coco//config/license_source:local_acquire": "@my_licence//:licenses",
        "//conditions:default": None,
    }),
)

toolchain(
    name = "my_popili_tc",
    toolchain = ":my_popili",
    toolchain_type = "@rules_coco//coco:toolchain_type",
)
```

For `coco_cc_library` and `coco_c_library`, set the version and the runtimes of that popili in `.bazelrc`
(`cc_test_runtime` is the runtime with GoogleMock and `coco/gmock_helpers.h`, or `cpp_runtime` without them):

```
common --@rules_coco//:version=1.5.8
common --@rules_coco//coco:cc_runtime=//path/to:cpp_runtime
common --@rules_coco//coco:cc_test_runtime=//path/to:cpp_test_runtime
common --@rules_coco//coco:c_runtime=//path/to:c_runtime
```

Use this when one `popili`, built in your repository, should run every target. A `toolchain()` without `target_settings`
or constraints, like the one above, matches every target, so it replaces rules_coco's own toolchains and no pin or flag
can select another one. Register only one such toolchain, since one registered after it would never be selected. For a
prebuilt `popili`, set `exec_compatible_with` on the `toolchain()` to the OS and CPU it runs on, so Bazel never runs it
on another execution platform.

A bring-your-own `coco_toolchain` does not see the licence settings on
[`coco.toolchain`](reference/extensions.md#coco.toolchain) or `coco_repositories`; those apply only to the toolchains
rules_coco creates. Set [`license_source`](reference/toolchain.md#coco_toolchain-license_source) (and
[`license_token`](reference/toolchain.md#coco_toolchain-license_token) or
[`auth_token_path`](reference/toolchain.md#coco_toolchain-auth_token_path) when the mode needs them) on the
`coco_toolchain` itself, or use the [`--@rules_coco//:license_source`](flags.md#license_source) flag.

[`popili_version`](reference/toolchain.md#coco_toolchain-popili_version) is the version of the `popili` binary the
toolchain points at, such as `"1.5.8"`; an alias such as `"stable"` is rejected. Under the local licence modes it
selects which licence file Popili gets. Because this toolchain serves every target, a target may ask only for this
version or for none. A target pinned to another version, or built with `--@rules_coco//:version` set to another version,
fails instead of running this `popili`:

```
@@//a:gen needs popili 1.5.1 (pinned by popili_version), but the bring-your-own coco_toolchain @@//tools:my_popili, which serves every target, is popili 1.5.8. ...
```

[`local_acquire_licenses`](reference/toolchain.md#coco_toolchain-local_acquire_licenses) gets the licence under
`local_acquire`, acquired when Bazel fetches repositories by a
[`coco_license_repository`](reference/repositories.md#coco_license_repository) declared in `MODULE.bazel`, with your own
`cocotec-licensing-server`:

```starlark
coco_license_repository = use_repo_rule("@rules_coco//coco:repositories.bzl", "coco_license_repository")

coco_license_repository(
    name = "my_licence",
    popili = "path/to/popili/bin",  # a directory holding cocotec-licensing-server, absolute or workspace-relative
    protocol_version = 6,  # the licence protocol version your popili reads: 6 for popili 1.5.x, 9 from 1.6.0-beta.3
)
```

The `select()` acquires only under `local_acquire`. To use `auto`, add the same entry for
`@rules_coco//config/license_source:auto`. If the toolchain's own `license_source` is either of these, also add one for
`@rules_coco//config/license_source:unset`.

`cocotec_licensing_server` is deprecated and ignored: the licence repository names the server.

See [`e2e/byo_toolchain`](../e2e/byo_toolchain).

## Execution platforms and cross-compilation

Bazel picks Popili by execution platform. For every registered version, rules_coco declares one toolchain per platform
Popili supports: Linux (x86_64 and aarch64), macOS (aarch64) and Windows (x86_64). Each toolchain is constrained to that
execution platform only. So actions such as [`coco_generate`](reference/defs.md#coco_generate) run on any of these
execution platforms, local or remote, whatever the target platform. Under the
[local licence modes](licensing.md#licence-modes) they always run on the host instead.

The Coco runtimes that [`coco_cc_library`](reference/cc.md#coco_cc_library) and
[`coco_c_library`](reference/c.md#coco_c_library) link are compiled for the target platform like any other `cc_library`,
so cross-compiling the generated code needs no extra configuration.

[`coco_verify_test`](reference/defs.md#coco_verify_test) and [`coco_fmt_test`](reference/defs.md#coco_fmt_test) run
Popili when the test runs, using the Popili of the execution platform the test runs on. On Bazel 9 that platform must
also match the test's target platform, so these tests need a target platform that Popili supports. Otherwise rules_coco
fails with a message naming the target platform.

The `.format` target of `coco_fmt_test` uses the Popili of the platform `bazel run` executes it on.
