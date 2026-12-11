#!/usr/bin/env bash
# Run a SageMath script and capture its output.
#
# Usage: run_sage.sh <script.sage>
#
# Like run_julia.sh / run_m2.sh this is a deliberately thin wrapper: the
# pipeline re-runs the whole cumulative script each time rather than keeping
# a Sage session alive (see SKILL.md step 6).
#
# Finding Sage -- in this order:
#   1. `sage` already on PATH.
#   2. $AG_SAGE: path to a `sage` executable (or to the env that contains it).
#   3. A conda/mamba environment named `sage` (the usual `mamba create -n sage
#      -c conda-forge sage` install) in the common conda roots.
# In case 3 the environment's bin/ directory is put on PATH first. That is not
# cosmetic: a conda-installed Sage fails at import time with
# "FileNotFoundError: 'gap'" if it is launched by absolute path without its
# environment's bin/ on PATH.
#
# `.sage` files go through Sage's preparser (R.<x,y> = QQ[], ^ as power,
# 1/2 as an exact rational, integer literals as Integer). A plain `.py` file
# is run as ordinary Python -- no preparser -- so it must `from sage.all import *`.

set -uo pipefail

if [ $# -lt 1 ]; then
  echo "Usage: $0 <script.sage>" >&2
  exit 2
fi

SCRIPT="$1"

if [ ! -f "$SCRIPT" ]; then
  echo "ERROR: script not found: $SCRIPT" >&2
  exit 2
fi

find_sage() {
  if command -v sage >/dev/null 2>&1; then
    command -v sage
    return 0
  fi
  if [ -n "${AG_SAGE:-}" ]; then
    if [ -x "$AG_SAGE" ] && [ ! -d "$AG_SAGE" ]; then echo "$AG_SAGE"; return 0; fi
    if [ -x "$AG_SAGE/bin/sage" ]; then echo "$AG_SAGE/bin/sage"; return 0; fi
  fi
  local roots=("${CONDA_ROOT:-}" "${MAMBA_ROOT_PREFIX:-}" "$HOME/miniforge3" "$HOME/mambaforge" \
               "$HOME/miniconda3" "$HOME/anaconda3" "$HOME/micromamba" "/opt/homebrew/Caskroom/miniforge/base" \
               "/opt/miniconda3" "/opt/conda")
  local r
  for r in "${roots[@]}"; do
    [ -n "$r" ] && [ -x "$r/envs/sage/bin/sage" ] && { echo "$r/envs/sage/bin/sage"; return 0; }
  done
  return 1
}

SAGE_BIN="$(find_sage)" || {
  echo "ERROR: SageMath not found. Install it (e.g. 'mamba create -n sage -c conda-forge sage') or set AG_SAGE to the sage executable." >&2
  echo "       Verification of Sage-side code cannot run without it." >&2
  exit 127
}

# Make sure the directory holding `sage` (and its sibling `gap`, etc.) is on PATH.
SAGE_DIR="$(cd "$(dirname "$SAGE_BIN")" && pwd)"
export PATH="$SAGE_DIR:$PATH"

"$SAGE_BIN" "$SCRIPT"
exit $?
