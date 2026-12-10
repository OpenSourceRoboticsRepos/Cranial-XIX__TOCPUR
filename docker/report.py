"""Summarise the reduced run (subset of seeds/horizons) from results/*.npy.
cost = uncollected reward (lower is better), averaged over the H days;
collected = collected true reward summed over the H days."""
import glob, os, re, sys
import numpy as np

rows = {}
for f in glob.glob("results/*.npy"):
    m = re.match(r"(\w+)-H(\d+)-s(\d+)\.npy", os.path.basename(f))
    if not m:
        continue
    meth, H, s = m.group(1), int(m.group(2)), int(m.group(3))
    st = np.load(f, allow_pickle=True).item()
    rows.setdefault((H, s), {})[meth] = st

methods = ["greedy", "top", "tocp"]
ok = True
print(f"{'H':>3} {'seed':>4} {'N':>3} {'M':>2} | " + " | ".join(f"{m:>6} cost  t[s] fail" for m in methods))
agg = {}
for (H, s) in sorted(rows):
    r = rows[(H, s)]
    any_st = next(iter(r.values()))
    line = f"{H:>3} {s:>4} {any_st['N']:>3} {any_st['M']:>2} | "
    cells = []
    for m in methods:
        if m not in r:
            cells.append(f"{'missing':>21}"); ok = False; continue
        st = r[m]
        c = float(np.mean(st['cost'])); t = st['time']; fl = int(np.sum(st['fail']))
        cells.append(f"{c:11.3f} {t:6.1f} {fl:4d}")
        agg.setdefault((H, m), []).append((c, t, fl))
        if np.isnan(c) and m == "greedy":
            ok = False  # greedy always returns a plan; NaN cost there is a real error
    print(line + " | ".join(cells))

# As in the paper (Fig. 5) and summary.py: NaN cost = MIP found no feasible plan within the
# time limit ("unfinished"); cost/time are averaged over instances where all methods finished.
print("\nPer horizon averages over instances finished by all methods (cost = uncollected reward per day, lower is better):")
for H in sorted({k[0] for k in agg}):
    seeds = sorted(s for (h, s) in rows if h == H)
    valid = [s for s in seeds if all(m in rows[(H, s)] and not np.isnan(np.mean(rows[(H, s)][m]['cost'])) for m in methods)]
    for m in methods:
        done = [s for s in seeds if m in rows[(H, s)]]
        unfinished = sum(np.isnan(np.mean(rows[(H, s)][m]['cost'])) for s in done)
        c = [float(np.mean(rows[(H, s)][m]['cost'])) for s in valid]
        t = [rows[(H, s)][m]['time'] for s in valid]
        fl = sum(int(np.sum(rows[(H, s)][m]['fail'])) for s in valid)
        print(f"[demo] H={H:<2} {m:6s} n_valid={len(valid)}/{len(seeds)} cost={np.mean(c) if c else float('nan'):.3f} "
              f"time={np.mean(t) if t else float('nan'):.1f}s unfinished={unfinished} days_infeasible={fl}")
sys.exit(0 if ok and rows else 1)
