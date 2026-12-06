---
venue: IROS
year: 2021
repo: Cranial-XIX__TOCPUR
url: https://github.com/Cranial-XIX/TOCPUR
commit: 868edde
paper: Team Orienteering Coverage Planning with Uncertain Reward
languages: Python
ros: none
upstream_docker: none
replication_files: CLAUDE.md, Dockerfile, docker/run_demo.sh, docker/run_main.py, docker/report.py
base_image: python:3.8-slim-bullseye
gpu_required: "no"
data: synthetic (random graphs generated from the seed, as in the paper's benchmark)
demo: "reduced paper benchmark: greedy / TOP MIP / TOCP MIP on 10 random instances (H in {2,4}, seeds 1-5, CBC capped at 60 s per solve), then upstream summary.py and plot.py (exp.pdf)"
run_command: docker build -t osrr/cranial-xix__tocpur:demo . && docker run --rm --name osrr_tocpur osrr/cranial-xix__tocpur:demo
result: success
result_detail: "30 runs in 10.5 min (3 jobs); avg uncollected reward/day on all-finished instances H=2: greedy 0.79, TOP 0.32, TOCP 0.30; H=4: greedy 1.34, TOP 0.46, TOCP 0.21; TOP unfinished 2/5 per H, TOCP 0/5; summary.npy + exp.pdf produced; [demo] RESULT: PASS"
fixes: none needed for the code; python-mip pinned to 1.13.0 (bundled open-source CBC, no Gurobi/CPLEX); MIP limit capped 1000 s -> 60 s via a wrapper monkeypatching mip.Model.optimize; matplotlib Agg backend for headless plot.py
image_size: 566 MB
build_minutes: 2
work_minutes: 45
date: "2026-12-06"
---

## Summary
TOCPUR is a small pure-Python repository (main.py, run.sh, summary.py, plot.py) implementing the paper's
iterative planner for multi-robot team orienteering coverage with uncertain, growing rewards, with three
single-day planners: greedy, exact TOP MIP and the proposed TOCP MIP. The MIPs are built with python-mip,
which ships the open-source CBC solver, so **no licensed solver (Gurobi/CPLEX) is required** and no shim
was needed. A Docker image (Python 3.8, mip 1.13.0) runs a reduced version of the paper's 600-instance benchmark
on CPU in about 10 minutes and the upstream summary/plot scripts headlessly. The qualitative findings
(TOCP lowest cost; TOP fails to find a plan within the time limit far more often than TOCP; MIPs much
slower than greedy) are reproduced on the subset.

## Repository
- main.py: `SingleDayMethod` (Floyd-Warshall, `greedy`, `top`, `tocp` MIPs, `optimize(max_seconds=1000)`), `PCP` (random instance from seed: N in {10..20}, M in {2..5}, budget, must-visit set, growth rates; `simulate()` over H iterations with ML reward estimation), `main(method, seed, H)` -> `results/<m>-H<H>-s<seed>.npy`.
- run.sh: 3 methods x H in {2,4,6,8,10} x seeds 1..120 (sequential; with a 1000 s per-solve limit this is days of CPU).
- summary.py -> summary.npy; plot.py -> exp.pdf (paper Fig. 5: avg cost, avg time, number unfinished).
- No Docker files, no tests, no data (instances are generated).

## Steps
1. Read README/code: only dependency `pip install mip`. python-mip uses CBC by default (Gurobi only if installed), so the open solver is the default path; confirmed in the build: `mip 1.13.0 CBC`.
2. Wrote `Dockerfile` (python:3.8-slim-bullseye; mip 1.13.0, numpy 1.21.6, matplotlib 3.4.3, seaborn 0.11.2, pandas, scipy pinned to 2021-era versions). Build took ~1.5 min, no errors.
3. `docker/run_main.py`: wrapper that imports upstream `main` unchanged and, if `TOCPUR_MAX_SECONDS` is set, caps the `max_seconds` passed to `mip.Model.optimize` (upstream 1000 s/solve would take hours per instance). `docker/run_demo.sh` runs methods x H x seeds with `xargs -P 3` (CPU only, 3 parallel processes as requested), then `docker/report.py`, upstream `summary.py` and `plot.py`.
4. First run: all 30 runs finished in 616 s, but my report printed `nan` means for TOP and flagged FAIL. The NaN costs are TOP instances where CBC found no feasible plan within the time limit (the paper's "unfinished" case; upstream summary.py skips them). Fixed report.py to follow the paper/summary.py protocol: count unfinished per method and average cost/time over instances finished by all methods.
5. Second full run from the rebuilt image: PASS (output below). Rendered exp.pdf checked visually: bars for H=2,4 drawn; the "Num. Unfinished" panel is saturated because plot.py counts the 115 seeds not run (and H=6..10) as unfinished.

## Result
```
[demo] methods=(greedy top tocp) H=(2 4) seeds=(1 2 3 4 5) mip_cap=60s jobs=3
[demo] all runs finished in 627 s
  H seed   N  M | greedy cost  t[s] fail |    top cost  t[s] fail |   tocp cost  t[s] fail
  2    1  20  2 |       1.891    0.0    0 |       0.970  120.6    0 |       0.900  120.8    0
  2    2  10  5 |       0.000    0.0    0 |         nan   63.7    0 |       0.000   30.9    0
  2    3  14  3 |       0.469    0.0    0 |       0.000   24.2    0 |       0.000    7.3    0
  2    4  14  5 |       0.000    0.0    0 |       0.000    2.5    0 |       0.000    3.9    0
  2    5  16  3 |       1.502    0.0    0 |         nan   61.8    0 |       0.811  120.8    0
  4    1  20  2 |       3.530    0.0    0 |       1.374  241.7    0 |       0.628  241.1    0
  4    2  10  5 |       0.000    0.0    0 |         nan   62.7    0 |       0.000   25.5    0
  4    3  14  3 |       0.484    0.0    0 |       0.000   21.1    0 |       0.000   11.8    0
  4    4  14  5 |       0.000    0.0    0 |       0.000    5.1    0 |       0.000   13.8    0
  4    5  16  3 |       1.469    0.0    0 |         nan   61.9    0 |       0.945  240.9    0

Per horizon averages over instances finished by all methods (cost = uncollected reward per day, lower is better):
[demo] H=2  greedy n_valid=3/5 cost=0.787 time=0.0s unfinished=0 days_infeasible=0
[demo] H=2  top    n_valid=3/5 cost=0.323 time=49.1s unfinished=2 days_infeasible=0
[demo] H=2  tocp   n_valid=3/5 cost=0.300 time=44.0s unfinished=0 days_infeasible=0
[demo] H=4  greedy n_valid=3/5 cost=1.338 time=0.0s unfinished=0 days_infeasible=0
[demo] H=4  top    n_valid=3/5 cost=0.458 time=89.3s unfinished=2 days_infeasible=0
[demo] H=4  tocp   n_valid=3/5 cost=0.209 time=88.9s unfinished=0 days_infeasible=0
-rw-r--r-- 1 root root 383852 Dec  6 00:58 exp.pdf
-rw-r--r-- 1 root root   3522 Dec  6 00:58 summary.npy
[demo] RESULT: PASS
```

Comparison with the paper (Fig. 5, 120 graphs per H, 1000 s limit; values read from the bar chart, approximate):

| H | paper avg cost TOP / TOCP / greedy | here TOP / TOCP / greedy (3 inst.) | paper avg time TOP / TOCP | here TOP / TOCP | paper unfinished TOP / TOCP (of 120) | here TOP / TOCP (of 5) |
|---|---|---|---|---|---|---|
| 2 | ~1.4 / ~0.5 / ~0.9 | 0.32 / 0.30 / 0.79 | ~10 / ~7 min | 0.8 / 0.7 min | ~44 / ~2 | 2 / 0 |
| 4 | ~2.2 / ~0.6 / ~1.1 | 0.46 / 0.21 / 1.34 | ~18 / ~10 min | 1.5 / 1.5 min | ~49 / ~5 | 2 / 0 |

- Reproduced: TOCP has the lowest cost at both horizons; TOP is unfinished far more often than TOCP (40% vs 0%, paper ~37-41% vs ~2-4%); MIP methods are orders of magnitude slower than greedy; cost grows with H for greedy/TOP but not for TOCP.
- Not reproduced on this subset: the paper's TOP cost is higher than greedy's; here TOP < greedy on the 3 instances finished by all methods (the 2 TOP-unfinished instances are excluded). With 3 instances this is not statistically meaningful.
- Times are not comparable: 60 s cap per solve (paper 1000 s), different CPU, CBC (the paper does not name the solver; the code uses python-mip/CBC by default).

## How to reproduce
```
git clone -b osrr-replication https://github.com/OpenSourceRoboticsRepos/Cranial-XIX__TOCPUR.git
cd Cranial-XIX__TOCPUR
docker build --progress=plain -t osrr/cranial-xix__tocpur:demo .
docker run --rm --name osrr_tocpur osrr/cranial-xix__tocpur:demo
# larger subset / upstream time limit, outputs copied to ./out:
docker run --rm --name osrr_tocpur -e DEMO_H="2 4 6 8 10" -e DEMO_SEEDS="$(seq -s' ' 1 20)" \
  -e TOCPUR_MAX_SECONDS= -e OUT_DIR=/out -v $PWD/out:/out osrr/cranial-xix__tocpur:demo
```
Build log: /data/ecervera/replication_scratch/Cranial-XIX__TOCPUR/build.log; run logs run1.log/run2.log and outputs out/, out2/ in the same folder.

## Limitations / notes
- Reduced benchmark: 10 of 600 instances (H=2,4; seeds 1-5) and a 60 s per-solve MIP cap instead of 1000 s; the full run.sh would take days of CPU time. Runs CPU only (no GPU needed at all), 3 parallel processes.
- Upstream summary.py/plot.py assume all 120 seeds x 5 horizons; with a subset they still run, but the "Num. Unfinished" panel counts not-run seeds as unfinished. docker/report.py gives the correct subset statistics.
- No Gurobi/CPLEX involved: python-mip's bundled CBC is the default solver of the upstream code.
- No upstream files were modified.
