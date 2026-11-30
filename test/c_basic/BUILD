load("@rules_cc//cc:defs.bzl", "cc_shared_library")
load("@rules_coco//coco:c.bzl", "coco_c_library")
load("@rules_coco//coco:defs.bzl", "coco_generate", "coco_package")
load("//test/simple:shared_library_test.bzl", "shared_library_test")

coco_package(
    name = "c_basic_test",
    srcs = glob(["src/**/*.coco"]),
    package = "Coco.toml",
)

coco_generate(
    name = "c_basic_test_c",
    language = "c",
    package = ":c_basic_test",
)

coco_c_library(
    name = "c_basic_test_lib",
    generated_package = ":c_basic_test_c",
)

# As test/simple:base_shared, for the C runtime, but analysed only.
cc_shared_library(
    name = "c_basic_shared",
    tags = ["manual"],
    deps = [":c_basic_test_lib"],
)

# The generated C calls none of the runtime, so only the link's inputs show whether it is linked.
shared_library_test(
    name = "c_basic_shared_test",
    expected_inputs = ["coco_c_runtime"],
    target_under_test = ":c_basic_shared",
)
