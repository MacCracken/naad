#!/usr/bin/env bash
# target-bits-check.sh — fail if src/ calls a builtin whose last bit depends on the target.
#
# f64_exp, f64_exp2, f64_ln, f64_log2 and f64_atan are x87 instructions on x86_64 and
# software elsewhere. Each is within 1 ulp, and they do not always agree, so a sound made
# with one is not the same bits on aarch64. The correctly rounded ganita_f64_*_cr are, and
# naad calls those (docs/adr/0011-exp-and-ln-are-correctly-rounded.md). No test can catch a
# new call in general: the two agree on most arguments.
#
# f64_sin, f64_cos, f64_pow, f64_tan and f64_tanh are the same software on every target.
#
# Usage:  ./scripts/target-bits-check.sh
set -euo pipefail

cd "$(dirname "$0")/.."

# Comments may name them; code may not.
FOUND="$(sed 's/#.*//' src/*.cyr | grep -cE '\bf64_(exp2?|ln|log2|atan)\(' || true)"
if [ "$FOUND" -ne 0 ]; then
    grep -nE '^[^#]*\bf64_(exp2?|ln|log2|atan)\(' src/*.cyr
    echo "$FOUND line(s) call a builtin that gives other bits on another target. Use ganita_f64_*_cr."
    exit 1
fi
echo "no call in src/ depends on the target for its bits"
