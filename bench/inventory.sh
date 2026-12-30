#!/bin/sh
set -eu
. ./lab-env
d() { docker --context colima-quay "$@"; }
test "$(d info --format '{{.Name}} {{.ID}}')" = "colima-quay $(cat .lab/engine-id)"
id=$(cat .lab/ref-id)
test "$(d inspect --format '{{.Id}}' ql-reference)" = "$id"
date -u
sysctl -n hw.model hw.ncpu hw.memsize machdep.cpu.brand_string
sw_vers
uptime
blood -V
docker-compose version
colima version
d version --format '{{.Client.Version}} {{.Server.Version}}'
d info --format '{{.NCPU}} {{.MemTotal}}'
node --version
node -p "require('./.lab/node_modules/playwright/package.json').version"
git -C .lab/upstream rev-parse HEAD
d inspect --size --format 'rootfs_bytes={{.SizeRootFs}} writable_bytes={{.SizeRw}} running={{.State.Running}}' ql-reference
d image inspect louislam/dockge:1.5.0 --format '{{.Id}} {{.Size}}' || d image inspect louislam/dockge@sha256:335c6368b880ecc203236ed89e6e5232e0d6578e8ef5920e4a502390451502bf --format '{{.Id}} {{.Size}}'
d image inspect busybox:1.37 --format '{{.Id}} {{.Size}}'
stat -L -f '%N %z bytes' build/quayline /opt/homebrew/bin/docker /opt/homebrew/bin/docker-compose
du -sk .lab/stacks .lab/config
shasum -a 256 build/quayline .lab/stacks/*/compose.yaml
du -sk "$HOME/.colima/_lima/colima-quay" "$HOME/.colima/_lima/_disks/colima-quay"
ssh -F "$HOME/.colima/_lima/colima-quay/ssh.config" lima-colima-quay "getconf PAGESIZE; sudo du -sk /var/lib/docker/volumes/qlrefdata/_data /var/lib/docker/volumes/qlrefstacks/_data /var/lib/docker/containers/$id/$id-json.log; df -k /var/lib/docker"
