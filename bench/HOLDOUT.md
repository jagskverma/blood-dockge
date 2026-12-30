# Reproduce the public holdout

Use a fresh project copy and a new, isolated quay VM. Keep the original results elsewhere. Do not run this against anyone’s stacks. One server owns loopback port 49371 and one disposable Dockge manager at a time owns 49372. The launch panel reserves loopback ports 49401–49411. The VM has no host shares. Run from dockge/. Use a trusted local account. Docker socket access is confined to this VM. The images execute third-party code with ordinary container networking.

## Set up the pinned tools

Follow step 1 of [the main instructions](README.md) and run `sh bench/reference.sh` to prepare the same pinned comparison image and base inventory. These field trials need the standard benchmark watcher at build/checks. The Chromium installation is optional for this API test. Keep the pinned Blood compiler, Socket.IO client, Node, Docker, Colima and Compose versions. Preserve the holdout source index, panel, versions, freeze records and image digest list. The other reports can be regenerated. Create an empty output directory for new samples. From the root of the fresh copy run the following in Bash with errors fatal.

```sh
set -eu
umask 077
. ./lab-env
r=results/holdout
h=.lab/holdout
mkdir -p "$h" "$r/checks" "$r/samples" "$r/times"
test -z "$(ls -A "$r/times")"
(cd bench && blood check && blood test --engine vm && blood build --release -o ../build/field)
(cd "$r" && shasum -a 256 -c freeze.sha256)
bash bench/field-stage.sh
build/field fixtures > "$r/cases.tsv"
shasum -a 256 .lab/holdout/ql*/ql*/compose.yaml > "$r/staged.sha256"
bash bench/field-replay.sh
bash bench/field-ref.sh init
```

Keep the original freeze manifest immutable. A compiler or relocation that yields a different executable needs a separate replay directory and a new build identity. Verify all other freeze entries first. Never describe a different executable as this holdout’s binary. The loader accepts a cached checkout in .lab/holdout/src or downloads each listed GitHub path by commit. File SHA-256 must match before use. Review the isolation recipes before running any workloads. Only the named image panel is eligible for execution.

The original acquisition used shallow Git checkouts of Docker’s and Haxxnet’s repositories, together with commit-pinned raw downloads for the application and guide files. The initial `bash bench/field-pull.sh` resolved source tags and captured IDs before measurement. Exact replay uses `field-replay.sh` and the recorded image manifest digests. It preserves the missing-image exclusion and refuses to replace any existing tag. Pulling current tags is a new experiment.

## Run the comparison

```sh
for arm in app ref; do
    build/field catalog "$arm" > "$r/$arm.tsv"
done
build/field denials > "$r/denials.tsv"
# Optional persistence audit. Verify the ID and label before copying.
id=$(cat "$h/refs/raw")
test "$(docker --context colima-quay inspect -f '{{.Name}} {{index .Config.Labels "quayline.study"}}' "$id")" = '/qlhold-raw holdout-v1'
mkdir -p "$h/roundtrip"
docker --context colima-quay cp "$id:/opt/stacks/." "$h/roundtrip/"
for f in "$h"/raw/qlh*/compose.yaml; do
    cmp "$f" "$h/roundtrip/${f#"$h"/raw/}"
done
bash bench/field-ref.sh live
shasum -a 256 -c "$r/staged.sha256"
for group in $(cut -f1 "$r/cases.tsv"); do
    build/field field "$group" check > "$r/checks/$group.tsv"
done
bash bench/field-trials.sh
build/field account > "$r/account.tsv"
# Optional, untimed follow-up for the frozen RabbitMQ image
bash bench/field-rabbit.sh
bash bench/field-clean.sh
colima stop quay
```

The initial run built the extra denial and route summaries separately after collecting the inputs. These report commands read saved files. The final source includes both commands. The manager binaries and timed execution path did not change.

The shell script takes the shared benchmark lock through Python for performance measurements only. Do not bypass the lock. An interrupted arm can leave an isolated test stack. Inspect its label, verify its pinned VM identity and resolve only that stack before repeating. The cleaner refuses running or unrelated managers. It deletes the recorded comparison containers and the labeled control network and database. The VM and pulled image cache remain available.

## Evidence layout

- sources.tsv contains one commit, path, cohort, namespace and SHA-256 per original file. The raw YAML remains private to the reproduction directory. No public templates, images, client credentials, daemon responses or log text accompany the report.
- ref.tsv and app.tsv record discovery, byte equality and same-content save. The last column on the reference is its bundled Compose config result. The manager API has no separate Compose validation call on save. persisted.tsv compares the disk copies. denials.tsv identifies full-line comments matching the frozen filter.
- panel.tsv fixes the launch cohort. cases.tsv expands it to isolated copies with the qlb prefix and optional portability copies with qlp. Checks are untimed qualification results. They include failures. The timers in checks/ are diagnostic only. Missing operations in panel-results.tsv were never reached. A port of zero in the probe column selects Redis or RabbitMQ diagnostics.
- times/ includes five alternating pairs per eligible workload. Each tab-separated record contains the run ID, operation, monotonic start and end in nanoseconds, elapsed microseconds and outcome. Session spans launch through the final inspected action. Result additionally includes harness setup and cleanup. Exclude pair zero. PrimeStop prepares a stopped service before the timed start. Ready rows include API latency. Inspect rows include service name, container ID, running state, start timestamp, image ID and restart count.
- summary.tsv gives nearest-rank distributions by workload and task, with ratios and reciprocal rates for time rows only. Idle RSS is the median of per-session medians. Session RSS is the median of each session’s largest sampled value. Sample columns follow [the main format](README.md). The reference tree runs in the guest. Host ref RSS files show only the short-lived Docker launcher. Use the guest samples for Dockge. account.tsv counts attempts and observed backends in retained pairs, including failed actions and empty responses. Raw catalog timings cover only operations supported by both managers.
