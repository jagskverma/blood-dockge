# Quayline lifecycle performance on synthetic fixtures

The [frozen public holdout](HOLDOUT.md) found substantial compatibility limits. Every matched public workload used Compose for lifecycle requests. Apply the following results only to the synthetic workload described here.

**Quayline completed all three operations faster than Dockge 1.5.0 at p50 and p95 in the final run.** The largest reduction was 46.282 ms on repeated Start. Restart saved 21.990 ms and Stop saved 26.293 ms at the median. The one-second stop grace period stayed in effect. Quayline used 2.92 MiB of idle manager RSS and 34.09 MiB at the median session peak.

[Raw trials](results/times.tsv) · [Statistics, rates and unrounded ratios](results/summary.tsv) · [Guest memory](results/guest.tsv) · [Load and sampler warnings](results/run.log) · [Reproduction](bench/README.md)

## Matched lifecycle actions

Times are p50 / p95 in milliseconds. Speedup divides Dockge p50 by Quayline p50. Change is Quayline’s relative time. The workload was one existing BusyBox service, with no mounts, on the same isolated Docker engine. The first Start in each fresh session used Compose. The repeated actions used the Engine API.

| Operation | Dockge | Quayline | Speedup | Time change |
|---|---:|---:|---:|---:|
| First Start after discovery | 113.358 / 238.409 | 106.413 / 126.815 | 1.0653× | −6.13% |
| Repeated Start | 119.845 / 194.465 | 73.563 / 95.260 | 1.6291× | −38.62% |
| Restart | 1,166.223 / 1,254.397 | 1,144.233 / 1,183.149 | 1.0192× | −1.89% |
| Stop | 1,105.737 / 1,136.564 | 1,079.444 / 1,094.657 | 1.0244× | −2.38% |
| Startup through first Start, active time | 738.435 / 1,449.867 | 216.909 / 252.255 | 3.4044× | −70.63% |

Quayline had the lower time in 5 of 6 first starts, 12 of 12 repeated starts, 9 of 12 restarts and 12 of 12 stops when paired by trial and cycle. Across **72 independent inspections** both products retained the same container ID and configured timeout, changed the start timestamp when expected and reached the requested state. These timings do not measure first creation, registry pulls, changed files or multi-service deployments.

## Optimization history and costs

The following medians come from separate seven-pair runs. Differences between runs include changes in machine load. Use the current paired data above for comparisons against Dockge.

| Quayline version, ms | Startup to discovery | First Start | Through first Start | Repeated Start | Restart | Stop |
|---|---:|---:|---:|---:|---:|---:|
| [Previous log release](results/pre-lifecycle/summary.tsv) | 54.166 | 158.426 | 240.067 | 115.029 | 1,178.501 | 1,120.773 |
| [Direct actions](results/lifecycle-probe/summary.tsv) | 37.376 | 153.370 | 213.288 | 76.392 | 1,148.731 | 1,084.127 |
| [Direct actions and discovery warnings](results/summary.tsv) | 84.063 | 106.413 | 216.909 | 73.563 | 1,144.233 | 1,079.444 |

The direct-action run still took 38.72% longer than its paired Dockge first Start. Its restart and stop p95 also lost to Dockge at 1,226.329 vs 1,185.115 ms and 1,143.503 vs 1,137.059 ms. Those losses illustrate the variability of the smaller gains. [Initial trial data](results/lifecycle-probe/times.tsv) and recalculated first-start totals for the [previous release](results/pre-lifecycle/first-start.tsv) and [direct-action run](results/lifecycle-probe/first-start.tsv) are retained.

The final version checks workspaces of up to 256 projects during discovery and flags warnings beside affected projects. This uses the existing normalized model cache. Dispatch still checks current files, the engine and conflicts. Larger workspaces skip early warnings. Compared with direct actions alone, discovery took 46.687 ms longer, the first Start took 46.957 ms less, and total active time through that start **increased 3.621 ms (+1.70%)**. This change moves most first-use validation earlier. It improves feedback before confirmation and costs time for users who only browse. Compared with the previous log release, total active time through first Start fell 9.65%.

## Memory and storage

Manager figures include helpers. Per-action rows are medians of 12 sampled maxima each. Session peaks cover the entire run, including Compose invocations. All values are MiB.

| Measurement | Dockge | Quayline | Change |
|---|---:|---:|---:|
| Idle manager tree, median | 307.00 | 2.92 | −99.05% |
| Logs attached, median | 307.63 | 2.92 | −99.05% |
| Repeated Start peak | 367.27 | 2.92 | −99.20% |
| Restart peak | 375.72 | 2.92 | −99.22% |
| Stop peak | 380.97 | 2.92 | −99.23% |
| Full manager tree, median of session peaks | 437.83 | 34.09 | −92.21% |
| Full manager tree, largest observation | 447.95 | 34.70 | −92.25% |
| Guest used, median idle | 546.00 | 360.83 | −33.91% |
| VM processes on host, median idle | 1,434.41 | 1,421.09 | −0.93% |
| Chromium tree, median | 395.98 | 348.83 | −11.91% |
| Chromium tree, maximum | 396.52 | 349.28 | −11.91% |

Against the previous Quayline release, median idle RSS increased 224 KiB (+8.09%) and the median session peak fell 27.41%. The VM remains the largest shared cost. Host VM idle p95 was slightly higher for Quayline at 1,451.98 vs 1,449.80 MiB. Sampling intervals were about 29 ms on the host and 39 ms in the guest. Two processes exited before the guest sampler read their final RSS. The Docker cgroup peak was 209.79 MiB under separate kernel accounting. Do not sum it with tree RSS.

The executable grew from 853,937 to 887,045 bytes (+3.88%). With the same installed Docker and Compose CLIs it totals 56,192,041 bytes against Dockge’s 920,080,384-byte root filesystem (−93.89%). Dockge’s image size field was 257,969,899 bytes. The packaging measures differ. Both products need the engine, VM, browser and workload image. Source, compiler caches and test tools are excluded.

The [before](results/before.txt) and [after](results/after.txt) inventories show unchanged binary and project hashes. Quayline’s stacks remained 12 KiB and client configuration 8 KiB. The deployment record stays in memory. Dockge’s writable layer remained 258,048 bytes, data 48 KiB and stacks 28 KiB. Its container log grew from 112 to 136 KiB (+21.43%). The guest filesystem grew 32 KiB and the sparse VM allocation grew 5,528 KiB across both arms. Those shared changes cannot be assigned to one manager.

## Discovery, status and logs

| Operation | Dockge p50 / p95 ms | Quayline p50 / p95 ms | Speedup |
|---|---:|---:|---:|
| Startup through authenticated discovery | 600.810 / 1,157.540 | 84.063 / 128.735 | 7.1471× |
| List three projects | 22.601 / 28.086 | 15.022 / 29.481 | 1.5045× |
| Open identical file | 2.889 / 7.062 | 0.567 / 0.724 | 5.0952× |
| Status including log attachment | 28.648 / 44.379 | 23.570 / 34.106 | 1.2154× |
| First log read after status | 0.784 / 1.083 | 0.482 / 0.626 | 1.6266× |
| Status through first log result | 29.530 / 45.498 | 24.243 / 34.549 | 1.2181× |
| Repeated log read | 0.445 / 0.928 | 0.250 / 0.365 | 1.7800× |
| 25 sequential log reads | 11.800 / 24.250 | 6.781 / 6.994 | 1.7402× |

List p95 was 4.97% slower for Quayline. All 312 measured log reads per product returned the expected marker. No Quayline read used the fallback. Median burst throughput was 3,687 vs 2,119 reads/s. See the [earlier log work](results/pre-lifecycle/BENCHMARK.md) and [original comparison](results/pre-stream/BENCHMARK.md).

## What changed

The [previous release](results/pre-lifecycle/BENCHMARK.md) started Docker CLI to identify the daemon and Compose to perform each mutation. Quayline now queries the daemon over the isolated VM socket on every action. The [Blood implementation](engine/lifecycle.blood) records one successful Compose deployment in memory. For an unchanged single service it compares a fresh filtered inventory with that record. Direct start also resolves the current image tag and bridge ID. No additional server, helper or disk cache is involved.

The first start per server and any operation that needs reconciliation still use Compose. This includes new or edited projects, multiple services and mounts. The direct path requires a simple explicitly tagged image and one network. It sends a single POST to a full immutable container ID, waits for Docker to confirm completion and never retries it with Compose. The request does not set a shorter timeout. The one-second grace period dominates restart and stop. A stopped BusyBox shell can exit with code 137 after Docker exhausts that period. A completed stop does not establish graceful application shutdown.

Each action requires the same authenticated request, project name confirmation, file policy, current revision and pinned daemon. Quayline rechecks the file before dispatch. Start and restart rebuild the conflict graph from current files, reusing normalized models for unchanged bytes. A confirmed stop remains available despite an unrelated or newly introduced conflict. The [live lifecycle test](results/cycle.txt) introduced a port collision after launch, tried an unconfirmed stop, changed the file and checked that a fresh Start applied a different command in a new container. [Browser checks](results/ui.txt) covered both discovery warnings, editing, pull/apply, persistence, stale writes and API denials. The update pulled the existing public image tag. It did not force a registry digest change.

The [two-service test](results/follow.txt) checked live output, stderr, redaction, 100 ordered lines out of 120, restart and stopped-project fallback. Multi-service actions in that test must use Compose. All [12 product and two harness tests](results/validation.txt) passed in Blood. These checks are separate from performance timing.

## Comparison method

- An Apple M5 Mac with 10 CPU cores, 24 GiB memory and macOS 27.2.1 ran the two products against one dedicated Colima VM with two vCPUs, 3 GiB configured RAM and Docker 29.5.2. The stock [Dockge 1.5.0](https://github.com/louislam/dockge/tree/bac498f97ffc33f7ffb2380bd68493de0719f4dd) arm64 image runs Node and Compose 2.34.0 inside the VM. Quayline runs natively with Homebrew Compose 5.1.4. Dockge includes login, a settings database, agents and terminal followers. Quayline serves a narrower local workflow. See the [implementation and license audit](DECISIONS.md).
- The benchmark held the shared advisory lock. It alternated product order for seven pairs. Run 0 warmed both managers. Each retained server session performed a warm sequence and two measured cycles. All six first starts and all 12 repeated starts per product used the same existing stopped service. Creation and edit reconciliation were tested separately. Startup includes launching the process or container and authenticating through the first discovery of three matching names. It excludes VM boot, browser paint and the already running test client.
- [Blood timing and assertions](bench/measure.blood) use a persistent local protocol adapter on each side. Dockge receives real Socket.IO events. Quayline receives authenticated HTTP requests. List waits for matching names, open compares file bytes, and status requires the running service. Dockge calls Compose up with orphan removal, restart and stop through its [stack handlers](https://github.com/louislam/dockge/blob/bac498f97ffc33f7ffb2380bd68493de0719f4dd/backend/stack.ts#L410-L436). The workload has no orphans or builds. Quayline never removes orphans. The test requires Compose on the first Quayline start and direct Engine acknowledgements for all subsequent timed actions.
- Independent Docker inspections outside each timed action require the same container ID and one-second timeout, a changed start timestamp for start and restart, and a stopped state with unchanged start timestamp for stop. No work is timed as complete on submission. The through-first-start row sums each session’s startup, repeated list, open and first start before taking percentiles. It excludes a deliberate 1.1-second pause.
- Log tests compare a ready marker in Dockge’s terminal buffer with a live Quayline subscription. Formatting, complete history lengths and line delivery delay can differ. Refresh includes status and the first read. A burst covers 25 further requests on one client, including instrumentation. Throughput divides 25 by the median burst duration. The visible UI still refreshes every three seconds.
- Manager RSS includes observed descendants of Quayline and all processes in Dockge’s guest cgroup. An 850 ms idle interval follows start. Another follows the 25 reads. Per-action peaks are the largest samples within each timed request. Full-session peaks cover startup, warmup, timed cycles and helpers. RSS can double-count shared pages, miss short-lived processes or undercount processes that exit during collection. Guest and VM memory overlap manager costs. Keep them separate. Chromium uses the same headless shell in separate 3.5-second sessions on a running project.
- Percentiles use nearest rank. The 12 action samples share six sessions, so consecutive requests are correlated. First-start and action p95 are sample maxima. This workload cannot establish tail guarantees for larger or busier deployments.

## Conflict graph

The original launch evidence remains valid for the unchanged preflight code. The scan and evidence checks were repeated. The generated corpus contains ten groups of ten single-service projects. Each group includes a duplicate loopback port, two writers on one guest bind path, two writers on one named volume, two owners of the same network with different Compose keys and a pair of intentional external and read-only consumers. Most services also share one provisioned external network. All 100 files normalized. Each launched project was checked while earlier projects remained present.

The first fixture design created a separate default network for each unrelated stack. Docker exhausted its address pools beginning at project 40. [That run](results/pool-exhaustion.tsv) had 44 successes and 56 failures. It was excluded. The corrected corpus uses a provisioned external default for the port and storage cases, preserving the ten conflicting network pairs. No daemon setting was changed.

[Launch observations](results/launch.tsv) and [the graph](results/graph.json) were checked by [independent fixture assertions](bench/proof.blood). See [machine-readable metrics](results/accuracy.tsv).

| Target | TP | FP | FN | Precision | Recall |
|---|---:|---:|---:|---:|---:|
| Planted resource ownership and write conflicts | 40 | 0 | 0 | 100% | 100% |
| Predicted launch blockers | 20 | 0 | 0 | 100% | 100% |

80 projects started. Docker rejected ten ports as allocated and ten networks for incorrect labels. Docker permitted all 20 dual-writer pairs. Inspection confirmed the same writable mount sources. The test did not demonstrate data corruption. Treating every resource warning as a launch failure would give 50% precision. No conflict was reported for the intentional sharing. This corpus does not measure performance on arbitrary third-party Compose files.

The 100-project graph matched the original JSON in every timed scan and [again](results/validation.txt) after [shutdown](results/shutdown.txt) without a running daemon. Serial scans took 1,436.376 / 1,603.325 ms p50 / p95 and four-worker scans took 461.295 / 499.827 ms. That is a 3.1138× median speedup from 69.62 to 216.78 projects/s. Median sampled peak RSS rose from 32.31 to 119.58 MiB (+270.07%). This is an internal Quayline comparison.
