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

"""rules_coco_bin, the companion binary that rules_coco's own actions run.

Released with each version of rules_coco, for every platform popili is. In a checkout of rules_coco
there is no release to download, so there `RULES_COCO_BIN` names a binary built from the sources in
`rules_coco_bin/`.
"""

load("//:version.bzl", "VERSION")
load(":platforms.bzl", "COCO_TOOLCHAIN_PLATFORMS", "archive_platform", "platform_binary_ext", "repository_host_platform")

RULES_COCO_BIN_TOOLCHAIN_TYPE = Label("//coco/private/rules_coco_bin_toolchains:toolchain_type")

# The path of a binary for the host, used instead of the released one.
_BINARY_ENV = "RULES_COCO_BIN"

# An archive of just the binary. TODO: nothing is published there yet.
_URL = "https://dl.cocotec.io/rules_coco/rules_coco_bin_{version}_{os}_{arch}{ext}.tar.gz"

# The SHA-256 of this version's archives, by "<os>_<arch>". Empty while none are published.
_SHA256 = {}

def _rules_coco_bin_toolchain_impl(ctx):
    # Here rather than in the repository rule, so that `bazel fetch --all` and `bazel vendor` work.
    if not ctx.file.binary:
        fail("rules_coco %s has no published rules_coco_bin for %s" % (VERSION, ctx.attr.platform))
    return [platform_common.ToolchainInfo(rules_coco_bin = ctx.file.binary)]

rules_coco_bin_toolchain = rule(
    implementation = _rules_coco_bin_toolchain_impl,
    attrs = {
        "binary": attr.label(
            doc = "The binary, or None if there is none for the platform, which fails when it is used.",
            allow_single_file = True,
            cfg = "exec",
        ),
        "platform": attr.string(
            doc = "The platform the binary runs on, for messages.",
            mandatory = True,
        ),
    },
)

def _rules_coco_bin_repository_impl(ctx):
    os, arch = ctx.attr.os, ctx.attr.arch
    platform = "%s_%s" % (os, arch)
    binary = "rules_coco_bin" + platform_binary_ext(os)

    local = ctx.getenv(_BINARY_ENV)
    if local and repository_host_platform(ctx.os.name, ctx.os.arch) == (os, arch):
        local = ctx.path(local)
        if not local.exists:
            fail("%s is %s, which does not exist" % (_BINARY_ENV, local))
        ctx.watch(local)
        ctx.symlink(local, binary)

        # So that a variable left set does not go unnoticed.
        # buildifier: disable=print
        print("using rules_coco_bin from %s, as %s is set" % (local, _BINARY_ENV))
    elif platform in _SHA256:
        archive_os, archive_arch = archive_platform(os, arch)
        ctx.download_and_extract(
            url = _URL.format(
                arch = archive_arch,
                ext = platform_binary_ext(os),
                os = archive_os,
                version = VERSION,
            ),
            sha256 = _SHA256[platform],
        )
    else:
        binary = None

    ctx.file("BUILD.bazel", """\
load("@rules_coco//coco/private:rules_coco_bin.bzl", "rules_coco_bin_toolchain")

rules_coco_bin_toolchain(
    name = "toolchain",
    binary = {binary},
    platform = "{platform}",
    visibility = ["//visibility:public"],
)
""".format(binary = repr(binary), platform = platform))

rules_coco_bin_repository = repository_rule(
    implementation = _rules_coco_bin_repository_impl,
    attrs = {
        "arch": attr.string(mandatory = True),
        "os": attr.string(mandatory = True),
    },
)

# buildifier: disable=unnamed-macro
def rules_coco_bin_repositories():
    """Declares and registers rules_coco_bin for every platform in `WORKSPACE` mode; MODULE.bazel does so for bzlmod."""
    for os, arch in COCO_TOOLCHAIN_PLATFORMS:
        rules_coco_bin_repository(
            name = "rules_coco_bin_%s_%s" % (os, arch),
            arch = arch,
            os = os,
        )
    native.register_toolchains("@rules_coco//coco/private/rules_coco_bin_toolchains:all")
