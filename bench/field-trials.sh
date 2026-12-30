#!/bin/bash
set -eu
umask 077
. ./lab-env
r=results/holdout
(cd "$r" && shasum -a 256 -c freeze.sha256 >/dev/null)
shasum -a 256 -c "$r/staged.sha256" >/dev/null
build/field sources >"$r/compatibility.tsv"
build/field panel-report >"$r/panel-results.tsv"
build/field eligible >"$r/eligible.txt"
cat "$r/panel-results.tsv"
vm="$HOME/.colima/_lima/colima-quay"
pid=$(lsof -t "$vm/vz-efi" | sort -u | head -1)
test -n "$pid"
printf '%s %s\n' "$pid" "$(cat "$vm/ha.pid")" > .lab/vmpids
test -z "$(docker --context colima-quay ps -q)"
sh bench/inventory.sh >"$r/before.txt"
python3 bench/field-lock.py > "$r/run.log" 2>&1
sh bench/inventory.sh >"$r/after.txt"
build/field field-report >"$r/summary.tsv"
(cd "$r" && shasum -a 256 -c freeze.sha256 >verified.txt)
