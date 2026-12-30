#!/bin/bash
# Recreate available tags only from the recorded digests, in a new empty test VM.
set -eu
umask 077
. ./lab-env
d(){ docker --context colima-quay "$@"; }
test "$(d info --format '{{.Name}} {{.ID}}')" = "colima-quay $(cat .lab/engine-id)"
tail -n +2 results/holdout/images.tsv | while IFS=$'\t' read -r tag id arch size digest; do
    if test "$id" = missing; then continue; fi
    [[ "$id" =~ ^sha256:[0-9a-f]{64}$ && "$digest" =~ @sha256:[0-9a-f]{64}$ ]]
    if ! d image inspect "$tag" >/dev/null 2>&1; then
        d pull "$digest"
        test "$(d image inspect -f '{{.Id}}' "$digest")" = "$id"
        d tag "$digest" "$tag"
    fi
    test "$(d image inspect -f '{{.Id}}' "$tag")" = "$id"
done
