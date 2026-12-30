#!/bin/bash
# One isolated manager container per workspace, one active at a time.
set -eu
umask 077
. ./lab-env
h=.lab/holdout
r=results/holdout
d(){ docker --context colima-quay "$@"; }
test "$(d info --format '{{.Name}} {{.ID}}')" = "colima-quay $(cat .lab/engine-id)"
test "$(d inspect -f '{{.State.Running}}' ql-reference)" = false
(cd "$r" && shasum -a 256 -c freeze.sha256 >/dev/null)
img=$(head -1 "$r/versions.txt")
mkdir -p "$h/refs"
create(){
  local group="$1"
  [[ "$group" =~ ^(raw|ql[bp][0-9]{3})$ ]]
  test ! -e "$h/refs/$group"
  d create --name "qlhold-$group" --network qlhold-control --publish 127.0.0.1:49372:5001 \
    --label quayline.study=holdout-v1 \
    --mount type=bind,source=/var/run/docker.sock,target=/var/run/docker.sock \
    --mount type=volume,source=qlhold-data,target=/app/data \
    -e DOCKGE_STACKS_DIR=/opt/stacks "$img" >"$h/refs/$group"
  id=$(cat "$h/refs/$group")
  # /opt/stacks belongs to the official image, or is created by docker cp.
  d cp "$h/$group/." "$id:/opt/stacks"
}
case "$1" in
init)
  test ! -e "$h/password"
  test -z "$(d network ls -q --filter name='^qlhold-control$')"
  test -z "$(d volume ls -q --filter name='^qlhold-data$')"
  test -z "$(d ps -aq --filter label=quayline.study=holdout-v1)"
  d network create --label quayline.study=holdout-v1 qlhold-control >/dev/null
  d volume create --label quayline.study=holdout-v1 qlhold-data >/dev/null
  openssl rand -hex 30 >"$h/password"
  create raw
  raw=$(cat "$h/refs/raw")
  trap 'd stop -t 3 "$raw" >/dev/null' EXIT
  d start "$raw" >/dev/null
  printf 'setup\n' | node bench/field-wire.mjs ref raw >"$h/setup"
  grep -q 'qlh001' "$h/setup"
  d exec "$raw" docker compose version
  ;;
live)
  test -s "$h/refs/raw"
  while read -r group rest; do create "$group"; done <"$r/cases.tsv"
  ;;
*) exit 2;;
esac
