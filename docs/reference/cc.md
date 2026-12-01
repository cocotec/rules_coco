<!-- Generated with Stardoc: http://skydoc.bazel.build -->

C++ integration macros for Coco-generated code.

<a id="coco_cc_runtime_shared"></a>

## coco_cc_runtime_shared

<pre>
load("@rules_coco//coco:cc.bzl", "coco_cc_runtime_shared")

coco_cc_runtime_shared(<a href="#coco_cc_runtime_shared-name">name</a>, <a href="#coco_cc_runtime_shared-popili_version">popili_version</a>)
</pre>

The Coco C++ runtime of `popili_version` as a shared library, for the `dynamic_deps` of shared libraries with code of that version. `@rules_coco//coco:cc_runtime_shared` is the runtime of the build's version. See [Shared libraries](../shared-libraries.md#popili-versions).

**ATTRIBUTES**


| Name  | Description | Type | Mandatory | Default |
| :------------- | :------------- | :------------- | :------------- | :------------- |
| <a id="coco_cc_runtime_shared-name"></a>name |  A unique name for this target.   | <a href="https://bazel.build/concepts/labels#target-names">Name</a> | required |  |
| <a id="coco_cc_runtime_shared-popili_version"></a>popili_version |  A registered Popili version, such as `"1.5.7"` or `"stable"`.   | String | required |  |


<a id="coco_cc_library"></a>

## coco_cc_library

<pre>
load("@rules_coco//coco:cc.bzl", "coco_cc_library")

coco_cc_library(<a href="#coco_cc_library-name">name</a>, <a href="#coco_cc_library-generated_package">generated_package</a>, <a href="#coco_cc_library-generated_packages">generated_packages</a>, <a href="#coco_cc_library-srcs">srcs</a>, <a href="#coco_cc_library-hdrs">hdrs</a>, <a href="#coco_cc_library-deps">deps</a>, <a href="#coco_cc_library-public_hdrs">public_hdrs</a>,
                <a href="#coco_cc_library-popili_version">popili_version</a>, <a href="#coco_cc_library-library_rule">library_rule</a>, <a href="#coco_cc_library-kwargs">**kwargs</a>)
</pre>

Creates a C++ library from Coco-generated C++ code.

The library depends on the Coco C++ runtime of its Popili version.


**PARAMETERS**


| Name  | Description | Default Value |
| :------------- | :------------- | :------------- |
| <a id="coco_cc_library-name"></a>name |  The name of the library target.   |  none |
| <a id="coco_cc_library-generated_package"></a>generated_package |  A coco_generate target (mutually exclusive with generated_packages)   |  `None` |
| <a id="coco_cc_library-generated_packages"></a>generated_packages |  Multiple coco_generate targets to merge into one library   |  `[]` |
| <a id="coco_cc_library-srcs"></a>srcs |  Hand-written C++ sources to add to the library.   |  `[]` |
| <a id="coco_cc_library-hdrs"></a>hdrs |  Hand-written C++ headers to add to the library.   |  `[]` |
| <a id="coco_cc_library-deps"></a>deps |  Other `cc_library` targets the library depends on, such as the library of each package this package depends on.   |  `[]` |
| <a id="coco_cc_library-public_hdrs"></a>public_hdrs |  The generated headers dependents may include, each named by file name or by a trailing part of its include path, such as `"sensors/ISensor.h"`. An entry that matches no header is an error. Default: `None`, all of them; `[]` makes them all private.   |  `None` |
| <a id="coco_cc_library-popili_version"></a>popili_version |  The registered Popili version whose runtime the library links, such as `"1.5.1"` or `"stable"`. The `coco_generate` targets in `generated_package` or `generated_packages` that have no `popili_version` of their own run with this version too, so pin the library like its `coco_generate` targets. `deps` is not affected: it is built as if the library had no pin. Default: `""`, the version the rest of the build uses. See [Pinning targets](../popili-versions.md#pinning-targets).   |  `""` |
| <a id="coco_cc_library-library_rule"></a>library_rule |  The rule or macro that compiles the library, such as a wrapper of cc_library adding your project's defaults. It is called with cc_library's attributes. None means rules_cc's cc_library.   |  `None` |
| <a id="coco_cc_library-kwargs"></a>kwargs |  Additional arguments passed to library_rule   |  none |


<a id="coco_cc_test_library"></a>

## coco_cc_test_library

<pre>
load("@rules_coco//coco:cc.bzl", "coco_cc_test_library")

coco_cc_test_library(<a href="#coco_cc_test_library-name">name</a>, <a href="#coco_cc_test_library-generated_package">generated_package</a>, <a href="#coco_cc_test_library-generated_packages">generated_packages</a>, <a href="#coco_cc_test_library-srcs">srcs</a>, <a href="#coco_cc_test_library-hdrs">hdrs</a>, <a href="#coco_cc_test_library-deps">deps</a>, <a href="#coco_cc_test_library-public_hdrs">public_hdrs</a>,
                     <a href="#coco_cc_test_library-popili_version">popili_version</a>, <a href="#coco_cc_test_library-library_rule">library_rule</a>, <a href="#coco_cc_test_library-kwargs">**kwargs</a>)
</pre>

Creates a C++ test library from Coco-generated C++ test code.

The library depends on the Coco C++ runtime of its Popili version. When the
`coco.cc_test_runtime` tag in MODULE.bazel (`cc_test_runtime_gmock` of `coco_repositories` in
WORKSPACE) names a GoogleMock library, it also depends on that library and on the runtime's
`coco/gmock_helpers.h`; without it, a library whose packages generate mocks fails to build.
See [GoogleMock](../code-generation.md#googlemock).


**PARAMETERS**


| Name  | Description | Default Value |
| :------------- | :------------- | :------------- |
| <a id="coco_cc_test_library-name"></a>name |  The name of the test library target.   |  none |
| <a id="coco_cc_test_library-generated_package"></a>generated_package |  A `coco_generate` target whose package sets `cpp_mocks` (mutually exclusive with `generated_packages`)   |  `None` |
| <a id="coco_cc_test_library-generated_packages"></a>generated_packages |  Multiple coco_generate targets to merge into one library   |  `[]` |
| <a id="coco_cc_test_library-srcs"></a>srcs |  Hand-written C++ sources to add to the library.   |  `[]` |
| <a id="coco_cc_test_library-hdrs"></a>hdrs |  Hand-written C++ headers to add to the library.   |  `[]` |
| <a id="coco_cc_test_library-deps"></a>deps |  Other `cc_library` targets the library depends on, such as the library of each package this package depends on.   |  `[]` |
| <a id="coco_cc_test_library-public_hdrs"></a>public_hdrs |  The generated test headers dependents may include, each named by file name or by a trailing part of its include path, such as `"runnable/RunnableMock.h"`. An entry that matches no header is an error. Default: `None`, all of them; `[]` makes them all private.   |  `None` |
| <a id="coco_cc_test_library-popili_version"></a>popili_version |  As for [`coco_cc_library`](#coco_cc_library-popili_version); the GoogleMock library is not affected either.   |  `""` |
| <a id="coco_cc_test_library-library_rule"></a>library_rule |  The rule or macro that compiles the library, such as a wrapper of cc_library adding your project's defaults. It is called with cc_library's attributes. None means rules_cc's cc_library.   |  `None` |
| <a id="coco_cc_test_library-kwargs"></a>kwargs |  Additional arguments passed to library_rule   |  none |


