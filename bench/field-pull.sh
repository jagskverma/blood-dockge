#!/bin/bash
set -eu
umask 077
. ./lab-env
d(){ docker --context colima-quay "$@"; }
test "$(d info --format '{{.Name}} {{.ID}}')" = "colima-quay $(cat .lab/engine-id)"
h=.lab/holdout
out=results/holdout
(cd "$out" && shasum -a 256 -c freeze.sha256 >/dev/null)
mkdir -p "$h/pulls"
printf 'image\tid\tplatform\tsize\trepo_digest\n' >"$out/images.tsv"
tail -n+2 "$out/panel.tsv" | cut -f5 | tr ',' '\n' | while read -r tag; do
  log="$h/pulls/${tag//\//_}"
  if ! d image inspect "$tag" >/dev/null 2>&1; then
    d pull "$tag" > "$log" 2>&1 || { sleep 2; d pull "$tag" >>"$log" 2>&1 || true; }
  fi
  if details=$(d image inspect --format '{{.Id}} {{.Architecture}} {{.Size}} {{index .RepoDigests 0}}' "$tag" 2>/dev/null); then
    echo "$tag $details" | tr ' ' '\t' >>"$out/images.tsv"
  else
    printf '%s\tmissing\n' "$tag" >>"$out/images.tsv"
  fi
done
