#!/bin/sh
# Run once after generating the three stacks and provisioning qlshared.
set -eu
umask 077
. ./lab-env
d() { docker --context colima-quay "$@"; }
test "$(d info --format '{{.Name}} {{.ID}}')" = "colima-quay $(cat .lab/engine-id)"
test ! -e .lab/ref-id
test ! -e .lab/password
image=louislam/dockge@sha256:335c6368b880ecc203236ed89e6e5232e0d6578e8ef5920e4a502390451502bf
d pull "$image"
d network create qlreference
d create --name ql-reference --network qlreference --publish 127.0.0.1:49372:5001 \
 --mount type=bind,source=/var/run/docker.sock,target=/var/run/docker.sock \
 --mount type=volume,source=qlrefdata,target=/app/data \
 --mount type=volume,source=qlrefstacks,target=/opt/stacks \
 -e DOCKGE_STACKS_DIR=/opt/stacks "$image" >.lab/ref-id
d cp .lab/stacks/. ql-reference:/opt/stacks/
openssl rand -hex 30 >.lab/password
trap 'd stop -t 3 ql-reference >/dev/null' EXIT
d start ql-reference
printf 'setup\nlist\n' | node bench/wire.mjs ref
d exec ql-reference docker compose version
