# Generating code

Code is generated from a [`coco_package`](packages.md) with `coco_generate`. Compile C++ and C with
[`coco_cc_library`](reference/cc.md#coco_cc_library) and [`coco_c_library`](reference/c.md#coco_c_library), and other
languages with their normal Bazel rules. See [where generated code goes](packages.md#where-generated-code-goes) for the
output layout and how to include generated headers.

## C++ code generation

To generate [C++ code](https://cocotec.io/popili/doc/stable/cpp/index.html):

```starlark
load("@rules_coco//coco:defs.bzl", "coco_generate")

coco_generate(
    name = "my_package_cc_src",
    language = "cpp",
    package = ":my_package",
)
```

Compile the generated C++ with [`coco_cc_library`](reference/cc.md#coco_cc_library), which adds the
[C++ runtime](https://cocotec.io/popili/doc/stable/cpp/runtime.html#cpp-runtime) as a dependency:

```starlark
load("@rules_coco//coco:cc.bzl", "coco_cc_library")

coco_cc_library(
    name = "my_package_cc",
    generated_package = ":my_package_cc_src",
)
```

Use it rather than a `cc_library` that depends on `@rules_coco//coco:cc_runtime`. `coco_cc_library` links the runtime of
its [`popili_version`](popili-versions.md#pinning-targets), fails if another version generated the code, and sets the
include path for the generated headers. `cc_runtime` is always the runtime of the build's version, so pinned code could
get the wrong one. The same goes for `coco_c_library` and `c_runtime`.

If your project wraps `cc_library` in a macro of its own, for example to add default `copts`, pass it as `library_rule`
and `coco_cc_library` calls it instead of rules_cc's `cc_library`, with the same attributes:

```starlark
load("@rules_coco//coco:cc.bzl", "coco_cc_library")
load("//tools:defs.bzl", "my_cc_library")

coco_cc_library(
    name = "my_package_cc",
    generated_package = ":my_package_cc_src",
    library_rule = my_cc_library,
)
```

Besides `generated_package`, `coco_cc_library` and [`coco_c_library`](reference/c.md#coco_c_library) (and their test
variants) take:

- `generated_packages`: several [`coco_generate`](reference/defs.md#coco_generate) targets compiled into one library;
  mutually exclusive with the `generated_package` attribute.
- `srcs`, `hdrs` and `deps`: hand-written sources, headers and dependencies to add to the library.
- `public_hdrs`: the generated headers dependents may include. By default that is all of them; `[]` makes them all
  private. An entry names a header by file name (`"ISensor.h"`) or, when several headers share a name, by a trailing
  part of its include path (`"sensors/ISensor.h"`). An entry that matches no header is an error.

Any other attribute, such as `copts` or `visibility`, is passed on to the rule that compiles the library: `library_rule`
when set, otherwise rules_cc's `cc_library`.

## C code generation

Enable the C runtime with `c = True` on [`coco.toolchain`](reference/extensions.md#coco.toolchain) (or
[`coco_repositories`](reference/repositories.md#coco_repositories)):

```starlark
coco.toolchain(
    versions = ["stable"],
    c = True,
)
```

To generate C code:

```starlark
load("@rules_coco//coco:defs.bzl", "coco_generate")

coco_generate(
    name = "my_package_c_src",
    language = "c",
    package = ":my_package",
)
```

Compile the generated C with [`coco_c_library`](reference/c.md#coco_c_library):

```starlark
load("@rules_coco//coco:c.bzl", "coco_c_library")

coco_c_library(
    name = "my_package_c",
    generated_package = ":my_package_c_src",
)
```

Link it like any other `cc_library`:

```starlark
cc_binary(
    name = "main",
    srcs = ["main.c"],
    deps = [":my_package_c"],
)
```

[`coco_c_test_library`](reference/c.md#coco_c_test_library) compiles the generated C test code; see
[Test code and mocks](#test-code-and-mocks).

## Output paths

Bazel has to be able to precompute the output paths of all rules. Since there are many settings in `Coco.toml` that can
affect output paths, these settings must be repeated on the [`coco_package`](reference/defs.md#coco_package) in the
`BUILD` file. If you forget to do this, you will get errors when running
[`coco_generate`](reference/defs.md#coco_generate) such as:

```
ERROR: example/BUILD:10:14: output 'example/Example.h' was not created
ERROR: example/BUILD:10:14: Generating cpp example_test failed: not all outputs were created or valid
```

If you see these errors then you need to make sure that the `BUILD` files contain mirrors of the settings in the
`Coco.toml` file. For example, suppose you have the following `Coco.toml` file.

```toml
[generator.cpp]
headerFileExtension = ".hpp"
runtimeHeaderFileExtension = ".h"   # required with a custom headerFileExtension
implementationFileExtension = ".cpp"
fileNameMangler = "LowerUnderscore"
includePrefix = "motor"
```

<!-- prettier-ignore -->
> [!IMPORTANT]
> With a custom `headerFileExtension` in `[generator.cpp]` or `[generator.c]`, `Coco.toml` must also set
> `runtimeHeaderFileExtension = ".h"` in the same section.

Then this would require the following in your `BUILD` file:

```starlark
coco_package(
    name = "my_package",
    srcs = glob(["src/**/*.coco"]),
    package = "Coco.toml",
    cpp_header_file_extension = ".hpp",        # Must match Coco.toml
    cpp_implementation_file_extension = ".cpp", # Must match Coco.toml
    cpp_file_name_mangler = "LowerUnderscore", # Must match Coco.toml
    cpp_include_prefix = "motor",              # Must match Coco.toml
)
```

| Coco.toml Setting                                                                                                                               | `coco_package` Attribute                                                                                |
| ----------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------- |
| [`generator.c.headerFileExtension`](https://cocotec.io/popili/doc/1.6/codegen/c/settings.html#generator.c.headerFileExtension)                  | [`c_header_file_extension`](reference/defs.md#coco_package-c_header_file_extension)                     |
| [`generator.c.implementationFileExtension`](https://cocotec.io/popili/doc/1.6/codegen/c/settings.html#generator.c.implementationFileExtension)  | [`c_implementation_file_extension`](reference/defs.md#coco_package-c_implementation_file_extension)     |
| [`generator.c.headerFilePrefix`](https://cocotec.io/popili/doc/1.6/codegen/c/settings.html#generator.c.headerFilePrefix)                        | [`c_header_file_prefix`](reference/defs.md#coco_package-c_header_file_prefix)                           |
| [`generator.c.implementationFilePrefix`](https://cocotec.io/popili/doc/1.6/codegen/c/settings.html#generator.c.implementationFilePrefix)        | [`c_implementation_file_prefix`](reference/defs.md#coco_package-c_implementation_file_prefix)           |
| [`generator.c.fileNameMangler`](https://cocotec.io/popili/doc/1.6/codegen/c/settings.html#generator.c.fileNameMangler)                          | [`c_file_name_mangler`](reference/defs.md#coco_package-c_file_name_mangler)                             |
| [`generator.c.flatFileHierarchy`](https://cocotec.io/popili/doc/1.6/codegen/c/settings.html#generator.c.flatFileHierarchy)                      | [`c_flat_file_hierarchy`](reference/defs.md#coco_package-c_flat_file_hierarchy)                         |
| [`generator.c.includePrefix`](https://cocotec.io/popili/doc/1.6/codegen/c/settings.html#generator.c.includePrefix)                              | [`c_include_prefix`](reference/defs.md#coco_package-c_include_prefix)                                   |
| [`generator.c.regeneratePackages`](https://cocotec.io/popili/doc/1.6/codegen/c/settings.html#generator.c.regeneratePackages)                    | [`c_regenerate_packages`](reference/defs.md#coco_package-c_regenerate_packages)                         |
| [`generator.cpp.headerFileExtension`](https://cocotec.io/popili/doc/stable/cpp/settings.html#generator.cpp.headerFileExtension)                 | [`cpp_header_file_extension`](reference/defs.md#coco_package-cpp_header_file_extension)                 |
| [`generator.cpp.implementationFileExtension`](https://cocotec.io/popili/doc/stable/cpp/settings.html#generator.cpp.implementationFileExtension) | [`cpp_implementation_file_extension`](reference/defs.md#coco_package-cpp_implementation_file_extension) |
| [`generator.cpp.headerFilePrefix`](https://cocotec.io/popili/doc/1.6/codegen/cpp/settings.html#generator.cpp.headerFilePrefix)                  | [`cpp_header_file_prefix`](reference/defs.md#coco_package-cpp_header_file_prefix)                       |
| [`generator.cpp.implementationFilePrefix`](https://cocotec.io/popili/doc/1.6/codegen/cpp/settings.html#generator.cpp.implementationFilePrefix)  | [`cpp_implementation_file_prefix`](reference/defs.md#coco_package-cpp_implementation_file_prefix)       |
| [`generator.cpp.fileNameMangler`](https://cocotec.io/popili/doc/stable/cpp/settings.html#generator.cpp.fileNameMangler)                         | [`cpp_file_name_mangler`](reference/defs.md#coco_package-cpp_file_name_mangler)                         |
| [`generator.cpp.flatFileHierarchy`](https://cocotec.io/popili/doc/stable/cpp/settings.html#generator.cpp.flatFileHierarchy)                     | [`cpp_flat_file_hierarchy`](reference/defs.md#coco_package-cpp_flat_file_hierarchy)                     |
| [`generator.cpp.includePrefix`](https://cocotec.io/popili/doc/stable/cpp/settings.html#generator.cpp.includePrefix)                             | [`cpp_include_prefix`](reference/defs.md#coco_package-cpp_include_prefix)                               |
| [`generator.cpp.regeneratePackages`](https://cocotec.io/popili/doc/stable/cpp/settings.html#generator.cpp.regeneratePackages)                   | [`cpp_regenerate_packages`](reference/defs.md#coco_package-cpp_regenerate_packages)                     |
| [`generator.cpp.generateMocks`](https://cocotec.io/popili/doc/stable/cpp/settings.html#generator.cpp.generateMocks)                             | [`cpp_mocks`](reference/defs.md#coco_package-cpp_mocks)                                                 |
| [`generator.csharp.regeneratePackages`](https://cocotec.io/popili/doc/1.6/codegen/csharp/settings.html#generator.csharp.regeneratePackages)     | [`csharp_regenerate_packages`](reference/defs.md#coco_package-csharp_regenerate_packages)               |
| [`generator.csharp.generateMocks`](https://cocotec.io/popili/doc/1.6/codegen/csharp/settings.html#generator.csharp.generateMocks)               | [`csharp_mocks`](reference/defs.md#coco_package-csharp_mocks)                                           |

Each package in a `*_regenerate_packages` list must be a dependency of the package, directly or through another package
in [`deps`](reference/defs.md#coco_package-deps), because Popili only regenerates dependencies. Otherwise the build
fails with `... is not a dependency of ...`.

### Include prefixes

Mirror the package's _effective_ value: the one in its own `Coco.toml`, or else the one it inherits from its workspace's
`Coco.toml` or receives from a dependency with `exportConfig = true` (see
[`includePrefix`](https://cocotec.io/popili/doc/stable/cpp/settings.html#generator.cpp.includePrefix),
[`exportConfig`](https://cocotec.io/popili/doc/stable/language/structure.html#package.exportConfig) and
[workspaces](https://cocotec.io/popili/doc/stable/language/structure.html#workspace)). A wrong
[`cpp_include_prefix`](reference/defs.md#coco_package-cpp_include_prefix) or
[`c_include_prefix`](reference/defs.md#coco_package-c_include_prefix) fails when compiling the package's own generated
code, as Popili wrote its includes with the `Coco.toml` value:

```
fatal error: 'motor/Foo.h' file not found
```

The path in the message names the value to set. Keep the two equal even for a package nothing depends on yet: a small
package may compile despite a mismatch, as its sources find headers in their own directory, and the packages that later
depend on it fail instead.

### Header name collisions

Two unrelated packages may both have `src/Types.coco`. Hand-written code including `"Types.h"` gets the copy from
whichever include directory comes first on the compiler's command line. Generated code finds its own package's copy, as
the including file's directory is searched first, but with
[`includeGuardStyle = "IncludeGuard"`](https://cocotec.io/popili/doc/stable/cpp/settings.html#generator.cpp.includeGuardStyle)
both copies share the guard `TYPES_H`, so a file that reaches both through generated headers silently loses the second.
Give one of the packages an `includePrefix`. The same holds for a dependency regenerated through `regeneratePackages`
under the same prefix as the original: link only one copy. A hand-written `Foo.h` beside a `.cc` file shadows a
generated one, for the same reason.
[`shortenIncludes = "SameDirectory"`](https://cocotec.io/popili/doc/stable/cpp/settings.html#generator.cpp.shortenIncludes)
does not work across packages; leave it unset.

## Test code and mocks

Popili writes two kinds of test code: code generated from the package's test sources (`testSources` in `Coco.toml`), and
mocks of its components
([`generateMocks`](https://cocotec.io/popili/doc/stable/cpp/settings.html#generator.cpp.generateMocks); see
[mock generation](https://cocotec.io/popili/doc/stable/cpp/testing.html#mock-generation)).
[`coco_cc_test_library`](reference/cc.md#coco_cc_test_library) and
[`coco_c_test_library`](reference/c.md#coco_c_test_library) compile this test code apart from the production library:

```starlark
coco_package(
    name = "example",
    srcs = glob(["src/**/*.coco"]),
    test_srcs = glob(["test/**/*.coco"]),  # testSources = ["test"] in Coco.toml
    cpp_mocks = "GMock",                   # generateMocks = "GMock" in Coco.toml
    package = "Coco.toml",
)

coco_generate(
    name = "example_cpp",
    language = "cpp",
    package = ":example",
)

coco_cc_library(
    name = "example_cc",
    generated_package = ":example_cpp",
)

coco_cc_test_library(
    name = "example_cc_tst",
    generated_package = ":example_cpp",
    deps = [":example_cc"],
)

cc_test(
    name = "example_test",
    srcs = ["example_test.cc"],
    deps = [
        ":example_cc_tst",
        "@googletest//:gtest_main",  # unless example_test.cc defines main()
    ],
)
```

Mocks follow the same rule as the other generator settings (see [Output paths](#output-paths)): set
`generateMocks = "GMock"` in `Coco.toml` _and_ `cpp_mocks = "GMock"` on [`coco_package`](reference/defs.md#coco_package)
to get mocks for `coco_cc_test_library`. With only the attribute set, the build fails with `output ... was not created`;
with only the setting, Popili writes mocks that no target uses. Compiling the mocks also needs a GoogleMock library,
named once for the whole build: see [GoogleMock](#googlemock).

Set [`test_source_roots`](reference/defs.md#coco_package-test_source_roots) for `test_srcs` in the same cases as
`source_roots` (see [Source roots](packages.md#source-roots)). [`e2e/smoke`](../e2e/smoke) is a tested example.

Each [`coco_generate`](reference/defs.md#coco_generate) target also creates a `<name>.tst` target with only the
generated test code, mocks included, for consumers other than the test libraries.
[`coco_test_outputs_name`](reference/defs.md#coco_test_outputs_name) from `@rules_coco//coco:defs.bzl` returns its name.

### GoogleMock

Besides the C++ runtime, [`coco_cc_test_library`](reference/cc.md#coco_cc_test_library) links GoogleMock and the
runtime's `coco/gmock_helpers.h` (`coco::SingleThreadedGMockHelper` and `coco::MultiThreadedGMockHelper`, for mocks that
act asynchronously). The runtime and the header come from the same Popili version as the generated code. Which
GoogleMock is set once, in the root module's `MODULE.bazel`, for every registered Popili version, for example the one
from `bazel_dep(name = "googletest", version = "...")`:

```starlark
coco.cc_test_runtime(gmock = "@googletest//:gtest")
```

In any other module the tag fails the build. So a module that other modules depend on, and whose own tests compile
mocks, declares it as a dev dependency, which Bazel ignores when the module is not the root:

```starlark
coco_dev = use_extension("@rules_coco//coco:extensions.bzl", "coco", dev_dependency = True)
coco_dev.cc_test_runtime(gmock = "@googletest//:gtest")
```

See [`coco.cc_test_runtime`](reference/extensions.md#coco.cc_test_runtime). In `WORKSPACE`, pass the GoogleMock library
as [`cc_test_runtime_gmock`](reference/repositories.md#coco_repositories-cc_test_runtime_gmock) to `coco_repositories`.
Without it, a `coco_cc_test_library` whose packages generate mocks fails to build, saying so; one over test source roots
alone links the plain runtime and needs no GoogleMock. `coco_c_test_library` links no GoogleMock; add it to `deps` if
your tests need it.

A `popili_version` on `coco_cc_test_library` applies to the C++ runtime and `coco/gmock_helpers.h`, but not to the
GoogleMock library. That library is built in the same configuration as the `coco_cc_test_library` itself and the
`cc_test` that depends on it. So a `cc_test` that depends on both the `coco_cc_test_library` and
`@googletest//:gtest_main` links one copy of googletest, not one per Popili version.

`MODULE.bazel` is evaluated before `select()` fires, so to pick a different GoogleMock per platform or compiler, point
the tag at an alias you own:

```starlark
# MODULE.bazel
coco.cc_test_runtime(gmock = "//third_party:gmock")
```

```starlark
# third_party/BUILD.bazel
alias(
    name = "gmock",
    actual = select({
        "//config:vendored_googletest": "//third_party/googletest:gmock",
        "//conditions:default": "@googletest//:gtest",
    }),
    visibility = ["//visibility:public"],
)
```

As the alias is built in the configuration of the `coco_cc_test_library` and not in that of its `popili_version`, a
`select()` in it never sees a `popili_version` pin; at most it sees `--@rules_coco//:version`. So it cannot choose a
GoogleMock by Popili version.

## C# code generation

To generate [C# code](https://cocotec.io/popili/doc/1.6/codegen/csharp/index.html):

```starlark
load("@rules_coco//coco:defs.bzl", "coco_generate")

coco_generate(
    name = "my_package_csharp_src",
    language = "csharp",
    package = ":my_package",
)
```

<!-- prettier-ignore -->
> [!NOTE]
> C# code generation produces `.cs` files but does not include compilation support. Bazel's C# rules are currently too
> primitive to provide a good integration. The generated C# files can be consumed by other build systems or IDEs.

With [`csharp_mocks`](reference/defs.md#coco_package-csharp_mocks) or test sources, the generated C# test code is in the
`<name>.tst` target; see [Test code and mocks](#test-code-and-mocks).
