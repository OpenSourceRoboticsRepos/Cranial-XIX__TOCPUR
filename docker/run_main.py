"""Wrapper around upstream main.py (unchanged).

Optionally caps the MIP solver time limit: upstream calls
Model.optimize(max_seconds=1000) per planning day. Set TOCPUR_MAX_SECONDS
to a smaller value (e.g. 60) to keep a reduced run within minutes.
python-mip ships the open-source CBC solver, so no Gurobi/CPLEX license is used.
Usage: python run_main.py <greedy|top|tocp> <seed> <H>
"""
import os
import sys

import matplotlib
matplotlib.use("Agg")
import mip

cap = os.environ.get("TOCPUR_MAX_SECONDS")
if cap:
    cap = float(cap)
    _orig = mip.Model.optimize

    def _optimize(self, *args, max_seconds=mip.INF, **kw):
        return _orig(self, *args, max_seconds=min(max_seconds, cap), **kw)

    mip.Model.optimize = _optimize

sys.path.insert(0, os.getcwd())
import main  # noqa: E402  (upstream module, from the working directory)

main.main(sys.argv[1], int(sys.argv[2]), int(sys.argv[3]))
