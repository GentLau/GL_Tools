#!/bin/bash
cd /tmp/p009_probe || exit 1
for s in headless_modify headless_other headless_report headless_tab headless_combo headless_generic headless_tab_dynamic2 headless_identity; do
  echo "=== $s ==="
  CDSHOME=/opt/eda/cadence/IC231 CDS_ROOT=/opt/eda/cadence/IC231 CDS_HOME=/opt/eda/cadence/IC231 \
  DISPLAY=127.0.0.1:150 timeout 180 /opt/eda/cadence/IC231/bin/virtuoso -nographE \
    -replay /tmp/p009_probe/$s.il -log /tmp/p009_probe/${s}_ic231.log \
    > /tmp/p009_probe/${s}_ic231.out 2>&1
  echo "$s EXIT=$?"
done
