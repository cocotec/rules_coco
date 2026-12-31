"""Runs rules_coco's companion binary in an action."""

# TODO: temporary. Remove this e2e once rules_coco's own rules use rules_coco_bin, as the tests of
# those rules then cover it.

# buildifier: disable=bzl-visibility
load("@rules_coco//coco/private:rules_coco_bin.bzl", "RULES_COCO_BIN_TOOLCHAIN_TYPE")

def _rules_coco_bin_stdout_impl(ctx):
    binary = ctx.toolchains[RULES_COCO_BIN_TOOLCHAIN_TYPE].rules_coco_bin
    out = ctx.actions.declare_file(ctx.label.name + ".txt")
    ctx.actions.run_shell(
        outputs = [out],
        tools = [binary],
        command = '"$1" > "$2"',
        arguments = [binary.path, out.path],
        toolchain = RULES_COCO_BIN_TOOLCHAIN_TYPE,
    )
    return [DefaultInfo(files = depset([out]))]

rules_coco_bin_stdout = rule(
    implementation = _rules_coco_bin_stdout_impl,
    toolchains = [RULES_COCO_BIN_TOOLCHAIN_TYPE],
)
