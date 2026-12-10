#!/bin/bash
# Reduced TOCPUR benchmark: methods x horizons x seeds (subset of upstream run.sh,
# which uses H in {2,4,6,8,10} x 120 seeds with a 1000 s MIP limit per day).
# Env: DEMO_H ("2 4"), DEMO_SEEDS ("1 2 3 4 5"), DEMO_METHODS ("greedy top tocp"),
#      TOCPUR_MAX_SECONDS (60, per MIP solve; empty = upstream 1000 s), DEMO_JOBS (3).
set -u
DEMO_H=${DEMO_H:-"2 4"}
DEMO_SEEDS=${DEMO_SEEDS:-"1 2 3 4 5"}
DEMO_METHODS=${DEMO_METHODS:-"greedy top tocp"}
DEMO_JOBS=${DEMO_JOBS:-3}
export TOCPUR_MAX_SECONDS=${TOCPUR_MAX_SECONDS-60}
WORK=${WORK:-/tmp/tocpur}
rm -rf "$WORK" && mkdir -p "$WORK" && cp /opt/TOCPUR/*.py "$WORK"/ && cd "$WORK"
mkdir -p logs results
echo "[demo] methods=($DEMO_METHODS) H=($DEMO_H) seeds=($DEMO_SEEDS) mip_cap=${TOCPUR_MAX_SECONDS:-1000}s jobs=$DEMO_JOBS"
T0=$(date +%s)
for H in $DEMO_H; do for s in $DEMO_SEEDS; do for m in $DEMO_METHODS; do
  echo "$m $s $H"
done; done; done | xargs -P "$DEMO_JOBS" -L 1 sh -c \
  'python /opt/TOCPUR/docker/run_main.py $0 $1 $2 > logs/$0-H$2-s$1.txt 2>&1 || echo "[demo] run failed: $0 s$1 H$2"'
echo "[demo] all runs finished in $(( $(date +%s) - T0 )) s"
python /opt/TOCPUR/docker/report.py; RC=$?
# upstream summary/plot (expect 120 seeds x 5 horizons; missing entries are skipped/NaN)
python -W ignore summary.py && MPLBACKEND=Agg python -W ignore plot.py && ls -l summary.npy exp.pdf
[ -n "${OUT_DIR:-}" ] && mkdir -p "$OUT_DIR" && cp -r results logs summary.npy exp.pdf "$OUT_DIR"/ 2>/dev/null
if [ $RC -eq 0 ]; then echo "[demo] RESULT: PASS"; else echo "[demo] RESULT: FAIL"; fi
exit $RC
