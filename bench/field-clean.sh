#!/bin/bash
# Only our explicitly recorded, stopped comparison managers and labeled control resources.
set -eu
umask 077
. ./lab-env
d(){ docker --context colima-quay "$@"; }
test "$(d info --format '{{.Name}} {{.ID}}')" = "colima-quay $(cat .lab/engine-id)"
for f in .lab/holdout/refs/*; do
    id=$(cat "$f")
    group=$(basename "$f")
    [[ "$id" =~ ^[a-f0-9]{64}$ && "$group" =~ ^(raw|ql[bp][0-9]{3})$ ]]
    test "$(d inspect -f '{{.Id}} {{.Name}} {{.State.Running}} {{index .Config.Labels "quayline.study"}}' "$id")" = "$id /qlhold-$group false holdout-v1"
done
for f in .lab/holdout/refs/*; do d rm -v "$(cat "$f")"; done
test "$(d volume inspect -f '{{index .Labels "quayline.study"}}' qlhold-data)" = holdout-v1
test "$(d network inspect -f '{{index .Labels "quayline.study"}}' qlhold-control)" = holdout-v1
d network rm qlhold-control
d volume rm qlhold-data
