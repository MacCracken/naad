#!/usr/bin/env bash
# naad 2.3.5, cyrius 6.7.18: filter_biquad_process_sample and noise_next_sample (white) retire far more instructions
# per sample than the loop bodies of their own block forms, filter_biquad_process_buffer and noise_fill_buffer.
# svara calls both once per sample, inside the tract's feedback loop, where a block form cannot run.
# Counts retired user instructions with perf_event_open from python3 (perf_event_paranoid <= 2; no perf binary).
# Each mode makes 1,024,000 calls or the same number of samples in 1,024-sample blocks; the per-sample modes also
# pay the probe's own loop, so the gap they show is an upper bound by about 20 instructions. Run from naad's root:
#   bash docs/development/issues/archived/repros/2026-11-16-per-sample-biquad-and-noise-cost-more-than-their-block-loops.sh
# Exits 1 while either per-sample call retires 50 or more instructions above its block form's per-sample cost.
set -u
root=$(pwd)
[ -f "$root/dist/naad.cyr" ] || { echo "run from naad's root (dist/naad.cyr not found)"; exit 2; }
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
cd "$d" || exit 2
mkdir -p lib
cp "$root/cyrius.cyml" .
cp "$root/cyrius.lock" . 2>/dev/null
cp -r "$root/lib/." lib/
cat > nb.cyr <<'EOF'
include "lib/hisab.cyr"
include "lib/goonj.cyr"
include "dist/naad.cyr"
fn main() {
    alloc_init(); args_init();
    var mode = atoi(argv(1));
    var sr = f64_from(44100);
    var ng = noise_new(NOISE_WHITE, 17);
    var bq = filter_biquad_new(NAAD_FILTER_BANDPASS, sr, f64_from(600), f64_from(2));
    var v = vec_new();
    var k = 0;
    while (k < 1024) { vec_push(v, f64_from(k)); k = k + 1; }
    var acc = 0;
    var i = 0;
    if (mode == 1) { while (i < 1024000) { acc = f64_add(acc, noise_next_sample(ng)); i = i + 1; } }
    if (mode == 2) { while (i < 1000) { noise_fill_buffer(ng, v); i = i + 1; } }
    if (mode == 3) { while (i < 1024000) { acc = filter_biquad_process_sample(bq, acc); i = i + 1; } }
    if (mode == 4) { while (i < 1000) { filter_biquad_process_buffer(bq, v); i = i + 1; } }
    return acc & 1;
}
EOF
mkdir -p dist && cp "$root/dist/naad.cyr" dist/
cyrius build nb.cyr nb > build.log 2>&1 || { tail -20 build.log; exit 2; }
python3 - ./nb <<'EOF'
import ctypes, os, struct, sys
libc = ctypes.CDLL(None, use_errno=True)
FLAGS = (1 << 0) | (1 << 5) | (1 << 6) | (1 << 12)   # disabled, no kernel, no hv, enable on exec
def count(argv):
    attr = ctypes.create_string_buffer(struct.pack("IIQQQQQ", 0, 128, 1, 0, 0, 0, FLAGS).ljust(128, b"\0"), 128)
    go_r, go_w = os.pipe(); ready_r, ready_w = os.pipe()
    pid = os.fork()
    if pid == 0:
        os.close(go_w); os.close(ready_r); os.write(ready_w, b"x"); os.read(go_r, 1)
        os.execv(argv[0], argv)
    os.close(go_r); os.close(ready_w); os.read(ready_r, 1)
    fd = libc.syscall(298, attr, pid, -1, -1, 0)
    if fd < 0:
        sys.exit(f"perf_event_open: errno {ctypes.get_errno()} (perf_event_paranoid must be <= 2)")
    os.write(go_w, b"x"); os.waitpid(pid, 0)
    return struct.unpack("Q", os.read(fd, 8))[0]
b = sys.argv[1]
best = lambda m: min(count([b, str(m)]) for _ in range(3))
base = best(0)
per = {m: (best(m) - base) / 1024000 for m in (1, 2, 3, 4)}
print(f"noise_next_sample (white)      {per[1]:6.1f} instructions per sample")
print(f"noise_fill_buffer              {per[2]:6.1f}")
print(f"filter_biquad_process_sample   {per[3]:6.1f}")
print(f"filter_biquad_process_buffer   {per[4]:6.1f}")
sys.exit(1 if per[1] - per[2] >= 50 or per[3] - per[4] >= 50 else 0)
EOF
