# Quayline log optimization and comparison

**Quayline beat Dockge on log reads and retained the memory advantage.** The first lookup after status took 0.462 ms at the median, down from 20.000 ms in the [previous release](../pre-stream/BENCHMARK.md). Dockge took 0.781 ms in this run. The combined status and log request also improved. Its median was 23.603 ms against 28.619 ms. Manager RSS with logs attached was 2.72 MiB against 308.08 MiB. These figures exclude the browser and VM.

[Raw measurements](times.tsv) · [Statistics and exact ratios](summary.tsv) · [Guest samples](guest.tsv) · [Load and sampler warnings](run.log) · [Reproduction](../../bench/README.md)

## Log latency and throughput

Each cell shows p50 / p95 in milliseconds. Ratios divide Dockge's median by Quayline's. All 312 measured reads per product returned the expected marker. No timed Quayline read used the fallback.

| Operation | Dockge ms | Quayline ms | Ratio |
|---|---:|---:|---:|
| First read after status | 0.781 / 2.020 | 0.462 / 1.096 | 1.6905× |
| Repeated read | 0.449 / 1.015 | 0.280 / 0.812 | 1.6036× |
| 25 sequential reads | 11.494 / 32.669 | 6.708 / 18.238 | 1.7135× |
| Status including stream setup | 27.799 / 62.713 | 23.119 / 58.196 | 1.2024× |
| Status through first log result | 28.619 / 64.817 | 23.603 / 58.992 | 1.2125× |

The median 25-read burst delivered **3,727 lookups/s** in Quayline and **2,175/s** in Dockge. This measures one client reading an existing tail. The 43.29× improvement over the previous 20 ms result compares separate runs. It includes both the new log reader and HTTP connection reuse. The paired ratios above use the same run window and include the cost of both API clients.

## Memory and storage

| RSS or used memory in MiB | Dockge | Quayline | Change |
|---|---:|---:|---:|
| Manager tree before status, median | 307.01 | 2.70 | −99.12% |
| Manager tree with logs attached, median | 308.08 | 2.72 | −99.12% |
| Manager tree, median of run peaks | 427.64 | 46.97 | −89.02% |
| Manager tree, largest observation | 447.92 | 51.86 | −88.42% |
| Guest used at idle, median | 515.49 | 322.98 | −37.35% |
| VM processes on host at idle, median | 1,266.64 | 1,260.45 | −0.49% |
| Browser tree at project view, median | 393.92 | 341.80 | −13.23% |
| Browser tree at project view, maximum | 394.39 | 342.25 | −13.22% |

Quayline's median RSS rose by 16 KiB between the two sampling windows in this workload. Compared with the [prior run](../pre-stream/summary.tsv), idle RSS rose by 32 KiB (+1.17%) and the median run peak rose by 896 KiB (+1.90%). This is a small measured cost. It is not an upper bound for eight high-volume streams. The guest cgroup memory.peak reached 210.48 MiB. It uses different accounting from summing process RSS. The sampler encountered four processes that exited between enumeration and reading their memory. Their final samples can be low. The host observed processes roughly every 30 ms and the VM roughly every 38 ms.

The executable grew from 837,317 to 853,937 bytes (+1.98%). Including the installed Docker and Compose CLI binaries gives 56,158,933 bytes against Dockge's 920,080,384-byte installed root filesystem (−93.90%). The original image size field was 257,969,899 bytes. These are different packaging measures. Both arms require the same engine, VM, browser and service image. Compiler caches, source, fixtures and benchmark tools are excluded.

The [before](before.txt) and [after](after.txt) inventories show unchanged stack hashes, host stacks at 12 KiB, client configuration at 8 KiB and no application database for Quayline. Dockge's writable layer remained 258,048 bytes, its data 48 KiB and stacks 28 KiB. Its own container log grew from 56 to 84 KiB (+50%). Guest Docker filesystem usage grew 44 KiB across both arms. The combined sparse VM allocation increased 8,868 KiB. Neither shared increase can be attributed to one product.

## Other paired results

| Operation | Dockge p50 / p95 ms | Quayline p50 / p95 ms | Ratio |
|---|---:|---:|---:|
| Startup through authenticated discovery | 574.539 / 610.042 | 54.166 / 119.358 | 10.6070× |
| List three projects | 30.656 / 99.628 | 13.711 / 33.535 | 2.2359× |
| Open identical file | 2.333 / 7.920 | 0.631 / 1.566 | 3.6973× |
| Start | 106.619 / 223.653 | 115.029 / 259.620 | 0.9269× |
| Restart | 1,161.259 / 1,281.949 | 1,178.501 / 1,296.578 | 0.9854× |
| Stop | 1,104.877 / 1,165.927 | 1,120.773 / 1,180.211 | 0.9858× |

Quayline took 7.89% longer to start, 1.48% longer to restart and 1.44% longer to stop at the median. All retained lifecycle checks confirmed the expected state and new start timestamps. The test shell loop could require forced termination after its one-second grace period. The [final inspection](shutdown.txt) recorded exit code 137 for the stopped BusyBox container. No claim of graceful application shutdown is implied.

The unchanged 100-project graph matched the stored JSON in every run. Serial scans took 1,541.377 / 2,747.750 ms and four-worker scans took 506.826 / 810.646 ms. This is a 3.0412× median speedup, from 64.88 to 197.31 projects/s, at a median sampled peak cost of 118.59 versus 32.16 MiB (+268.80%). This comparison is internal to Quayline.

## What was compared

An Apple M5 Mac with 10 CPU cores, 24 GiB of memory and macOS 27.2.1 ran both products on the same dedicated Colima VM with two vCPUs, 3 GiB configured RAM and Docker 29.5.2. See [hardware, release and binary hashes](before.txt) and the [reproduction procedure](../../bench/README.md). The upstream service ran inside the stock Dockge 1.5.0 arm64 image with Compose 2.34.0. Quayline ran natively with Homebrew Compose 5.1.4 over a Unix socket. Neither implementation used an emulated engine. The original has its own Node server, login, settings database, agent protocol and PTY log followers. The earlier measurements and original methodology remain in the [pre-stream report](../pre-stream/BENCHMARK.md). These differences affect both resource use and latency.

The [Dockge browser view](dockge.png) and [Quayline view](project.png) were exercised on the same qlsignal project. The [UI checks](ui.txt) cover creation, edit, validation, deployment, status, restart, pull/apply, log visibility, stop, disk reload, stale write and API denials. The update used an existing public image tag. It verified pull and apply, without forcing a different registry digest.

## Change under test

The earlier server launched a Compose process per log request and measured 20.000 ms p50 against 0.734 ms for Dockge. The new [Blood reader](../../engine/logs.blood) follows Docker stdout and stderr over the VM Unix socket. It keeps a bounded redacted tail for the selected project. The HTTP server reuses authenticated connections and polls the browser and Docker sockets in the same loop. There is no dedicated background process. The UI still refreshes every three seconds.

An initial smoke test saw an empty first read when Docker flushed the headers ahead of the frames. On a new subscription, the reader now waits for the first burst within one shared 15 ms deadline. The status timing includes attachment. The separate refresh timing also includes the subsequent log lookup. Silent services may cost the full deadline. Short-lived, stopped, disconnected, unsupported or larger projects retain the Compose path and can still incur the previous subprocess cost.

[Two-service checks](follow.txt) verified 100 ordered lines after 120 numbered writes, stderr, sensitive-line redaction, new output between reads without another status request, restart and the stopped-project fallback. Nine product tests and two benchmark tests passed in Blood. The browser workflow passed against the release build. These checks are separate from the timed marker comparisons.

## Conflict graph

The original launch evidence remains valid for the unchanged preflight code. The scan and evidence checks were repeated. The generated corpus contains ten groups of ten single-service projects. Each group includes a duplicate loopback port, two writers on one guest bind path, two writers on one named volume, two owners of the same network with different Compose keys and a pair of intentional external and read-only consumers. Most services also share one provisioned external network. All 100 files normalized. Each launched project was checked while earlier projects remained present.

The first fixture design created a separate default network for each unrelated stack. Docker exhausted its address pools beginning at project 40. [That run](pool-exhaustion.tsv) had 44 successes and 56 failures. It was excluded. The corrected corpus uses a provisioned external default for the port and storage cases, preserving the ten conflicting network pairs. No daemon setting was changed.

[Launch observations](launch.tsv) and [the graph](graph.json) were checked by [independent fixture assertions](../../bench/proof.blood). See [machine-readable metrics](accuracy.tsv).

| Target | TP | FP | FN | Precision | Recall |
|---|---:|---:|---:|---:|---:|
| Planted resource ownership and write conflicts | 40 | 0 | 0 | 100% | 100% |
| Predicted launch blockers | 20 | 0 | 0 | 100% | 100% |

80 projects started. Docker rejected ten ports as allocated and ten networks for incorrect labels. Docker permitted all 20 dual-writer pairs. Inspection confirmed the same writable mount sources. The test did not demonstrate data corruption. Treating every resource warning as a launch failure would give 50% precision. No conflict was reported for the intentional sharing. This corpus does not measure performance on arbitrary third-party Compose files.

## Measurement boundaries

- The measurement lock serializes participating sessions. The seven runs alternate which manager goes first. Run 0 warms both products. Each of six retained launches per product includes a warm sequence and two timed cycles. Startup includes process or container start and authentication through discovery of the same three names. It excludes browser paint and VM boot. The engine and image layers are warm.
- A persistent Node protocol adapter calls the real Socket.IO and HTTP endpoints. Blood measures over identical local pipes. Discovery waits for the list event. Open compares the YAML bytes. Each start, restart and stop is independently checked with Docker inspect. The pull operation is tested separately because registry latency and digest changes are uncontrolled.
- Logs means retrieving a tail containing the ready marker. The Dockge client requests the current terminal buffer. Quayline must return a live stream result. A fallback or absent marker fails a measured cycle. The benchmark checks matching observable content for this task. It does not require identical history lengths, formatting or per-byte throughput. The first lookup follows status, before any repeated request. Refresh starts before status and ends after that first lookup. Each cycle then times 25 sequential repeat reads. Burst throughput is 25 divided by the median time for a complete burst, including per-read instrumentation.
- The 850 ms idle window follows a start before status. A second 850 ms window follows the reads while the project remains attached. Host RSS sums descendants of the native binary. Guest RSS sums resident pages across the entire Dockge cgroup. Both include observed helpers. RSS can count shared pages multiple times. Short-lived processes can fall between samples. The Chromium measurements use the same headless browser on a running project in separate 3.5-second sessions. The guest and VM metrics overlap the manager costs and must not be added together.
- All percentiles use nearest rank. There are six retained starts, 12 first lookups, 12 bursts and 300 repeat reads per product. P95 for startup and for first reads is the sample maximum. Repeated reads share sessions, so they are correlated. The workload is a local BusyBox service with a one-second stop grace period. Timing includes transport and client parsing. This comparison does not establish how quickly a newly emitted log line reaches the browser.

