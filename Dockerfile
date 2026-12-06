# TOCPUR (IROS 2021) -- Team Orienteering Coverage Planning with Uncertain Reward.
# CPU-only. Python 3.8 + python-mip 1.13 (bundles the open-source CBC solver, so no
# Gurobi/CPLEX license is needed) + numpy/matplotlib/seaborn.
#
# Build:
#   docker build --progress=plain -t osrr/cranial-xix__tocpur:demo .
# Reduced benchmark (greedy/TOP/TOCP, H in {2,4}, seeds 1-5, MIP cap 60 s, 3 jobs):
#   docker run --rm --name osrr_tocpur osrr/cranial-xix__tocpur:demo
# Options: -e DEMO_H="2 4 6" -e DEMO_SEEDS="1 2 3" -e DEMO_METHODS="greedy tocp"
#          -e TOCPUR_MAX_SECONDS=  (empty = upstream 1000 s/solve)  -e DEMO_JOBS=3
#          -e OUT_DIR=/out -v $PWD/out:/out   (copy results/, logs/, summary.npy, exp.pdf)
# Full upstream run (600 instances x 3 methods, many hours):
#   docker run --rm --name osrr_tocpur_full osrr/cranial-xix__tocpur:demo \
#     bash -c 'cd /tmp && cp /opt/TOCPUR/*.py /opt/TOCPUR/run.sh . && MPLBACKEND=Agg bash run.sh'
FROM python:3.8-slim-bullseye
ENV PYTHONUNBUFFERED=1 MPLBACKEND=Agg
RUN pip install --no-cache-dir "mip==1.13.0" "numpy==1.21.6" "matplotlib==3.4.3" "seaborn==0.11.2" "pandas==1.3.5" "scipy==1.7.3"
COPY . /opt/TOCPUR
RUN python -c "import mip; m=mip.Model(); print('mip', mip.__version__, m.solver_name)"
WORKDIR /opt/TOCPUR
CMD ["/opt/TOCPUR/docker/run_demo.sh"]
