#!/bin/bash
# Rehydrate the frozen manifest. Only these 209 regular files are scored.
set -eu
umask 077
. ./lab-env
h=.lab/holdout
r=results/holdout
(cd "$r" && shasum -a 256 -c freeze.sha256 >/dev/null)
tail -n +2 "$r/sources.tsv" | while IFS=$'\t' read -r name kind repo rev file digest; do
    [[ "$name" =~ ^qlh[0-9]{3}$ && "$rev" =~ ^[a-f0-9]{40}$ ]] || exit 1
    case "$kind" in docker|community) folder="${repo#*/}";; *) folder="$repo";; esac
    src="$h/src/$folder/$file"
    if ! test -f "$src"; then
        mkdir -p "$(dirname "$src")"
        curl -qfsSL --retry 2 "https://raw.githubusercontent.com/$repo/$rev/$file" -o "$src"
    fi
    test ! -L "$src"
    test "$(shasum -a 256 "$src" | cut -d' ' -f1)" = "$digest"
    mkdir -p "$h/raw/$name"
    cp "$src" "$h/raw/$name/compose.yaml"
done
test "$(ls -1 "$h/raw" | wc -l | tr -d ' ')" = 209
