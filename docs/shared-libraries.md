# Shared libraries

[`coco_cc_library`](reference/cc.md#coco_cc_library) and [`coco_c_library`](reference/c.md#coco_c_library) go in a
[`cc_shared_library`](https://bazel.build/reference/be/c-cpp#cc_shared_library) like any other library. The one thing
that requires some care is to ensure that the program gets one copy of the Coco runtime.

## One shared library

If you only have a single shared library containing Coco generated code, then there is nothing to declare.

```starlark
cc_shared_library(
    name = "controller",
    deps = [":controller_cc"],
)
```

`controller` will contain the generated Coco code and the runtime.

## Several shared libraries

When several shared libraries contain Coco code, rules_cc needs the runtime in a shared library of its own, listed in
the `dynamic_deps` of each of them. rules_coco provides `@rules_coco//coco:cc_runtime_shared` for C++ and
`@rules_coco//coco:c_runtime_shared` for C:

```starlark
cc_shared_library(
    name = "controller",
    dynamic_deps = ["@rules_coco//coco:cc_runtime_shared"],
    deps = [":controller_cc"],
)

cc_shared_library(
    name = "monitor",
    dynamic_deps = ["@rules_coco//coco:cc_runtime_shared"],
    deps = [":monitor_cc"],
)
```

Use these rather than a `cc_shared_library` of your own: a program can contain only one shared library that provides the
runtime, so every module has to use the same one. They are not supported on Windows.

If one of your shared libraries has another in its `dynamic_deps`, only that other one needs the shared runtime:

```starlark
cc_shared_library(
    name = "middle",
    dynamic_deps = [":controller"],
    deps = [":middle_cc"],
)
```

Without the shared runtime, rules_cc fails with one of:

```
Two shared libraries in dependencies link the same  library statically. Both //:controller and //:monitor link statically @@+coco+io_cocotec_coco_cc_runtime__1_5_8//:runtime
```

```
The following libraries were linked statically by different cc_shared_libraries but not exported:
cc_shared_library //:controller:
  "@@+coco+io_cocotec_coco_cc_runtime__1_5_8//:runtime",
```

## Popili versions

`@rules_coco//coco:cc_runtime_shared` always resolves to the runtime of the build's version: either the default, or
[`--@rules_coco//:version`](flags.md#version). If you use [`popili_version`](popili-versions.md#pinning-targets) then
you need to ensure that the correct version of the runtime is used. This can be done by declaring a specific version of
the runtime using `coco_cc_runtime_shared`, or `coco_c_runtime_shared` for C:

```starlark
load("@rules_coco//coco:cc.bzl", "coco_cc_runtime_shared")

coco_cc_runtime_shared(
    name = "coco_runtime_1_5_7",
    popili_version = "1.5.7",
)

cc_shared_library(
    name = "controller",
    dynamic_deps = [":coco_runtime_1_5_7"],
    deps = [":controller_cc"],  # popili_version = "1.5.7"
)
```

## Extra deps for the runtime

The Boost libraries [older compilers](old-compilers.md) need are header-only, so normally they should not affect shared
libraries. If a library registered with [`coco.cc_runtime_deps`](reference/extensions.md#coco.cc_runtime_deps) has
compiled code that your own shared libraries also link, it has to be in only one of them. Use your own runtime shared
library instead of rules_coco's, and either link the library into it:

```starlark
cc_shared_library(
    name = "coco_runtime",
    deps = [
        "@rules_coco//coco:cc_runtime",
        "//third_party:foo",
    ],
)
```

or give it a shared library of its own, in the runtime's `dynamic_deps`.

Generated code should still be compiled with [`coco_cc_library`](reference/cc.md#coco_cc_library), not a `cc_library`
that depends on `cc_runtime`; see [C++ code generation](code-generation.md#c-code-generation).
