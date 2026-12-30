#!/bin/bash
# Untimed follow-up only. Compare two immediate probes and two delayed probes.
set -eu
umask 077
. ./lab-env
h=.lab/holdout
r=results/holdout
d(){ docker --context colima-quay "$@"; }
id=$(cat "$h/refs/qlb207")
test "$(d info -f '{{.ID}}')" = "$(cat .lab/engine-id)"
test "$(d inspect -f '{{.Name}} {{.State.Running}} {{index .Config.Labels "quayline.study"}}' "$id")" = '/qlhold-qlb207 false holdout-v1'
check_clean(){
  test -z "$(d ps -aq --filter label=com.docker.compose.project=qlb207)"
  test -z "$(d network ls -q --filter label=com.docker.compose.project=qlb207)"
  test -z "$(d volume ls -q --filter label=com.docker.compose.project=qlb207)"
}
down(){ d compose -p qlb207 --env-file /dev/null -f "$h/qlb207/qlb207/compose.yaml" down --volumes --timeout 3 >/dev/null 2>&1; }
check_clean
trap 'd stop -t 3 "$id" >/dev/null;down' EXIT
d start "$id" >/dev/null
printf 'delay_s\tinitial_ping\tstate_at_9s\tfinal_ping\tprelaunch_error\timage\n' >"$r/rabbit-followup.tsv"
for delay in 0 6 6 0; do
    check_clean
    printf '%s\n' login open start | node bench/field-wire.mjs ref qlb207 rabbitmq >"$h/rabbit-repro"
    grep -q '^compose$' "$h/rabbit-repro"
    test "$delay" -eq 0 || sleep "$delay"
    initial=failed
    if d exec qlb207-rabbitmq-1 rabbitmq-diagnostics -q ping >/dev/null 2>&1; then initial=ok;fi
    sleep "$((9-delay))"
    state=$(d inspect -f '{{.State.Status}}/{{.State.ExitCode}}' qlb207-rabbitmq-1)
    image=$(d inspect -f '{{.Image}}' qlb207-rabbitmq-1)
    final=failed
    if d exec qlb207-rabbitmq-1 rabbitmq-diagnostics -q ping >/dev/null 2>&1; then final=ok;fi
    prelaunch=no
    if d logs qlb207-rabbitmq-1 2>&1 |grep -q 'application_start_failure,rabbitmq_prelaunch'; then prelaunch=yes; fi
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$delay" "$initial" "$state" "$final" "$prelaunch" "$image" >>"$r/rabbit-followup.tsv"
    down
done
