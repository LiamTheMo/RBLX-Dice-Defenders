#!/bin/sh
# Step 1: best base decks (no traits) for solo and coop at no / mid / max die upgrades. Logs and json land in reports/sim.
cd "$(dirname "$0")/../.." || exit 1
for cfg in "solo 0 solo_none" "solo 0.5 solo_mid" "solo 1 solo_max" "coop 0 coop_none" "coop 0.5 coop_mid --starts=10 --pool=12 --rounds=0 --finals=3 --seeds=3" "coop 1 coop_max --starts=10 --pool=12 --rounds=0 --finals=3 --seeds=3"; do
  set -- $cfg
  mode=$1; frac=$2; name=$3; shift 3
  [ -f reports/sim/$name.json ] || python3 -u tools/sim/search.py $mode $frac "$@" --out reports/sim/$name.json > reports/sim/$name.log 2>&1
done
