#!/bin/sh
# Step 1: best base decks (no traits) for solo and coop at no / mid / max die upgrades. Logs and json land in reports/sim.
cd "$(dirname "$0")/../.." || exit 1
for cfg in "solo 0 solo_none" "solo 0.5 solo_mid" "solo 1 solo_max" "coop 0 coop_none" "coop 0.5 coop_mid" "coop 1 coop_max"; do
  set -- $cfg
  [ -f reports/sim/$3.json ] || python3 -u tools/sim/search.py $1 $2 --out reports/sim/$3.json > reports/sim/$3.log 2>&1
done
