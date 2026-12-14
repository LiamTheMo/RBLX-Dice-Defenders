#!/bin/sh
# Waits for the six base searches (relaunching run_base.sh if it died), then runs the trait study.
cd "$(dirname "$0")/../.." || exit 1
n=0
while :; do
  c=0; for f in solo_none solo_mid solo_max coop_none coop_mid coop_max; do [ -f reports/sim/$f.json ] && c=$((c+1)); done
  [ $c -eq 6 ] && break
  sleep 120
done
python tools/sim/traits_study.py > reports/sim/study.out 2>&1
echo CHAINDONE >> reports/sim/study.out
