#!/bin/sh
set -eu
umask 077
d() { docker --context colima-quay "$@"; }
test "$(d info --format '{{.Name}} {{.ID}}')" = "colima-quay $(cat .lab/engine-id)"
test "$(d inspect --format '{{.Id}}' ql-reference)" = "$(cat .lab/ref-id)"
test "$(d inspect --format '{{.State.Running}}' ql-reference)" = false
compose() { d compose -p qlsignal -f .lab/stacks/qlsignal/compose.yaml "$@"; }
compose up -d --pull never
server=''
cleanup() {
  if test -n "$server"; then kill "$server" 2>/dev/null || true; fi
  d stop -t 3 ql-reference >/dev/null
  compose stop
}
trap cleanup EXIT
d start ql-reference
attempt=0
until curl --max-time 2 -fsS -o /dev/null http://127.0.0.1:49372/ 2>/dev/null; do attempt=$((attempt+1)); test "$attempt" -lt 80; sleep .25; done
node bench/browser.mjs ref
d stop -t 3 ql-reference
build/quayline serve .lab/stacks >.lab/link &
server=$!
until test -s .lab/link; do kill -0 "$server"; sleep .1; done
node bench/browser.mjs app
