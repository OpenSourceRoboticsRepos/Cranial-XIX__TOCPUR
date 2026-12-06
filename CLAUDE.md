# CLAUDE.md

## What this is
Code for "Team Orienteering Coverage Planning with Uncertain Reward" (TOCPUR, Liu, Xiao, Stone, IROS 2021).
A team of M robots starts at depot v1 = node 0 and repeatedly (H iterations / "days") plans tours under a
length budget, collecting the cumulative reward that grew on each vertex since its last visit. The reward
growth rate is unknown and is estimated online (maximum likelihood mean of observed growth). Each iteration
solves one single-day planning problem with one of three methods:
- `greedy`: heuristic (must-visit vertices first, then best reward/distance ratio).
- `top`: exact Team Orienteering Problem MIP (each vertex at most once, MTZ subtour elimination).
- `tocp`: the proposed Team Orienteering Coverage Planning MIP (vertices may be revisited; single-commodity flow connectivity).
"cost" = reward left uncollected (lower is better).

## Dependencies
`pip install mip` (python-mip; ships the open-source CBC solver, so no Gurobi/CPLEX license is involved), numpy,
matplotlib, seaborn.

## Run
- `python main.py <greedy|top|tocp> <seed> <H>` -> `results/<method>-H<H>-s<seed>.npy` (needs `results/` dir).
  Instance is random from the seed (N in {10..20}, M in {2..5}, budget, must-visit set, growth rates).
- `run.sh`: full benchmark, 3 methods x H in {2,4,6,8,10} x seeds 1..120, MIP limit 1000 s/iteration (many days of CPU).
- `summary.py` -> `summary.npy` (means over seeds where all methods finished); `plot.py` -> `exp.pdf` (paper Fig. 5).

## Architecture (main.py)
- `SingleDayMethod`: graph, Floyd-Warshall shortest paths, `greedy`, `top`, `tocp` (MIP models with python-mip, `optimize(max_seconds=1000)`).
- `PCP`: random instance generation (or `init_from_file`), `simulate()` loop over H iterations: estimate rewards, plan, evaluate (`evaluate_matrix`: budget and must-visit feasibility), update estimates.
- `main()` saves stats (cost per day, fail flags, time).

## Docker (replication files, untracked)
- `Dockerfile`: python:3.8-slim-bullseye, mip 1.13.0 (CBC), numpy 1.21, matplotlib 3.4, seaborn 0.11. CPU only.
- `docker/run_main.py`: wrapper calling upstream `main.main()`; env `TOCPUR_MAX_SECONDS` caps the per-solve MIP time limit (monkeypatches `mip.Model.optimize`).
- `docker/run_demo.sh` (default CMD): reduced benchmark (env `DEMO_H`, `DEMO_SEEDS`, `DEMO_METHODS`, `DEMO_JOBS`, `TOCPUR_MAX_SECONDS`, `OUT_DIR`), then `docker/report.py` (per-instance + per-horizon table), upstream `summary.py` and `plot.py`; prints `[demo] RESULT: PASS|FAIL`.
- Build/run: `docker build -t osrr/cranial-xix__tocpur:demo . && docker run --rm --name osrr_tocpur osrr/cranial-xix__tocpur:demo`

<!-- osrr-prebuilt-image -->
- Prebuilt image (instead of building): the fork's GitHub Actions workflow (`.github/workflows/osrr-docker.yml`)
  builds this Dockerfile on every push to `osrr-replication` and publishes it as a public package (linux/amd64):
  `docker pull ghcr.io/opensourceroboticsrepos/cranial-xix__tocpur:demo`
  `docker tag ghcr.io/opensourceroboticsrepos/cranial-xix__tocpur:demo osrr/cranial-xix__tocpur:demo`
  then use the same `docker run` command as above. The demo itself still runs locally (data/GPU as noted above).
