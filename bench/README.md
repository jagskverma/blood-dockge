# Repeat the comparison

Use a fresh copy of this directory without .lab/ and a new, **disposable** Colima profile named quay. Never repurpose an existing profile. The initializer refuses to adopt one. Run from dockge/. The reproduction writes into results/ and .lab/. Preserve any earlier evidence first.

1. Install the versions in the main README, Node 26, Python 3 and Chromium headless shell. Use a local, trusted Mac account. Build both executables and prepare isolated inputs.

```sh
umask 077
./quay build
./quay harness
(. ./lab-env && cd bench && blood test --engine vm)
./quay init
. ./lab-env
mkdir -p results
git clone --depth 1 --branch 1.5.0 https://github.com/louislam/dockge.git .lab/upstream
test "$(git -C .lab/upstream rev-parse HEAD)" = bac498f97ffc33f7ffb2380bd68493de0719f4dd
cmp DOCKGE-LICENSE .lab/upstream/LICENSE
npm install --prefix .lab --no-audit --no-fund playwright@1.61.1 socket.io-client@4.8.1
.lab/node_modules/.bin/playwright install chromium --only-shell
# Set CHROME to the absolute chrome-headless-shell executable if the installed revision differs from 1228.
docker --context colima-quay pull busybox:1.37
docker --context colima-quay image inspect busybox:1.37 --format '{{.RepoDigests}}'
build/checks generate
```

The BusyBox tag resolved to sha256:5b0da975d434fb4475a57a353c505122dffbe8b066b7414a3a4391e20bc41028. Verify the digest before the launch test. For an exact replay if it changes, pull the old digest and tag it busybox:1.37 inside the **new test VM**. A live update test will still resolve the current tag. The reference script pulls the pinned Dockge manifest digest directly.

2. Test the corpus. generate owns the fixture directories exclusively. Do not point it at any real files. launch and clean are restricted to the disposable context. clean tears down only qlcase0 through qlcase99. The external network, volumes and guest test paths remain until this test VM is retired.

```sh
build/checks launch > results/launch.tsv
./quay scan .lab/corpus > results/graph.json
test "$?" -eq 1
build/checks verify > results/accuracy.tsv
build/checks clean
sh bench/reference.sh
build/checks cycle > results/cycle.txt
build/checks follow > results/follow.txt
```

The Blood cycle test uses its own qlcycleprobe project, the existing qlshared network and loopback port 49223. It checks creation through Compose, engine actions, live conflict detection, confirmation, revision rejection and reconciliation of an edited command. It refuses to reuse an existing container and tears down its own project.

The Blood follow test uses its own temporary qltailprobe project and refuses to reuse existing containers. It verifies ordered retention after 120 lines, stderr, redaction, new output across two reads without intervening status requests, restart and fallback on stop. The test tears down that project. Use a private umask for the generated link and credentials.

3. Run the UI checks, including the pull. They require registry connectivity. Stop any existing Quayline instance first. Use the isolated stacks directory, never real projects. The temporary fourth project stays out of the three-project timing set.

```sh
./quay demo > .lab/link &
server=$!
sleep 1
node bench/browser.mjs > results/ui.txt
kill "$server"
name=$(awk '/^PASS/{print $NF}' results/ui.txt)
case "$name" in qlui[0-9]*) mv ".lab/stacks/$name" ".lab/$name" ;; *) exit 1 ;; esac
```

4. Collect paired trials. The macOS VM process is identified by the open vz-efi file in this profile. The host agent PID is in ha.pid. Recompute both after each boot. The clock and RSS sampling scripts expect a Linux guest with cgroup v2, a 4 KiB page size and Lima SSH profile. The lock is advisory. Do not bypass it. Keep the machine awake.

```sh
vm="$HOME/.colima/_lima/colima-quay"
pid=$(lsof -t "$vm/vz-efi" | sort -u | head -1)
test -n "$pid"
printf '%s %s\n' "$pid" "$(cat "$vm/ha.pid")" > .lab/vmpids
ps -p "$pid" -o command=
sh bench/inventory.sh > results/before.txt
python3 bench/lock.py 7 > results/run.log 2>&1 || exit 1
sh bench/inventory.sh > results/after.txt
build/checks report > results/summary.tsv
docker --context colima-quay inspect --size -f '{{.SizeRootFs}} {{.SizeRw}}' ql-reference
docker --context colima-quay ps -a --format '{{.Names}} {{.Status}}'
```

A nonzero harness exit invalidates the run. Inspect the last task and observed output in times.tsv. If interrupted, stop only ql-reference and qlsignal in colima-quay. For example, run `docker --context colima-quay stop ql-reference` and `docker --context colima-quay compose -p qlsignal -f .lab/stacks/qlsignal/compose.yaml stop`. Use `colima stop quay` when done. There is no global Docker cleanup.

## Data dictionary

- launch.tsv records JSON name, successful start, JSON stderr and JSON inspection output. graph.json is the exact CI artifact. proof.blood checks all 100 launch observations and reconstructs the expected edge set independently of graph.blood. pool-exhaustion.tsv is the preserved unsuccessful first design with isolated defaults.
- times.tsv has trial, operation, start and finish in monotonic nanoseconds, duration in microseconds and observed output. Run 0 is excluded. Warmup operations stay separate. The warm-start row reports the first start of an existing stack in each fresh manager session. Each Quayline session must use Compose for that operation and Engine for the two subsequent timed start, restart and stop cycles. A different route fails the run. The independent inspections verify the container ID, running flag, start timestamp and configured one-second timeout. The through-first-start row sums each session’s measured usable, warm-list, warm-open and warm-start durations before calculating percentiles. It excludes the deliberate 1.1-second sleep. The storage rows contain bytes, with no latency meaning. Inspect rows are independent checks outside timed API tasks.
- *.rss records host monotonic ns, root RSS KiB, inclusive tree RSS KiB and combined VZ plus host agent RSS KiB. browser-* uses the Chromium server PID. ref* on the Mac only tracks the transient docker start process. Use guest.tsv for Dockge.
- guest.tsv has host arrival ns, guest uptime, container tree RSS KiB, cgroup current and peak bytes, and guest used KiB. The last field is MemTotal minus MemAvailable. File cache, shared pages and VM allocation make these different accounting methods. Never sum all columns.
- summary.tsv uses nearest-rank percentiles. For each row, old is Dockge or serial and new is Quayline or four-worker. The reciprocal rate columns apply only to microsecond timings. They describe single-request service rate at the median. Each scan processes 100 projects. The action-specific RSS rows use the maximum observed in each individual timed window and omit windows with no sample. Counts are included. Compare full-session peaks separately.

Each cycle records logs as the first lookup after status and refresh as the complete status and log pair. The repeat rows time 25 subsequent lookups per cycle. Burst covers all 25 including timer and reporting overhead. Divide 25 by the burst duration in seconds for measured throughput. The adapter rejects a Quayline fallback or missing marker during these measurements. The attached row records another 850 ms of memory after the reads. The idle row samples the period before status. The first paired run in results/stream-probe/ is a smoke test only. See results/pre-stream/ for the previous release and its separate protocol.

The earlier timing pass in results/pilot/ used the 2 ms read loop. It lacks guest samples during the paired trials and is excluded from the release comparison. The current sampler waits for the guest before timing. If SSH readiness fails, use the profile-specific SSH configuration to check that the test VM is running before retrying.
