#!/usr/bin/env python3
"""Builds rules_coco_bin from source, for running this e2e locally.

Does nothing when RULES_COCO_BIN already names a binary, as in CI.
"""

import os
import shutil
import subprocess
from pathlib import Path

_HERE = Path(__file__).resolve().parent
_SOURCE = _HERE.parent.parent / "rules_coco_bin"
_STAGED = _HERE / "staged"
_BAZELRC = _STAGED / "rules_coco_bin.bazelrc"


def main():
    if os.environ.get("RULES_COCO_BIN"):
        # A binary staged earlier would override the variable.
        _BAZELRC.unlink(missing_ok=True)
        return

    # rules_coco_bin/.bazelversion applies, whichever Bazel the e2e runs with.
    env = {name: value for name, value in os.environ.items() if name != "USE_BAZEL_VERSION"}
    subprocess.run(["bazel", "build", "//:rules_coco_bin"], cwd=_SOURCE, env=env, check=True)

    name = "rules_coco_bin" + (".exe" if os.name == "nt" else "")
    _STAGED.mkdir(exist_ok=True)
    # A copy, as a later build may replace or remove the one in bazel-bin. Bazel's outputs are
    # read-only, so an earlier copy cannot be overwritten.
    binary = _STAGED / name
    binary.unlink(missing_ok=True)
    shutil.copy(_SOURCE / "bazel-bin" / name, binary)
    _BAZELRC.write_text(f'common "--repo_env=RULES_COCO_BIN={binary.as_posix()}"\n')


if __name__ == "__main__":
    main()
