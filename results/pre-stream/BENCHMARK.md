# Comparison protocol and findings

## What was compared

An Apple M5 Mac with 10 CPU cores, 24 GiB of memory and macOS 27.2.1 ran both products on the same dedicated Colima VM with two vCPUs, 3 GiB configured RAM and Docker 29.5.2. See [hardware, release and binary hashes](before.txt) and the [reproduction procedure](../../bench/README.md). The upstream service ran inside the stock Dockge 1.5.0 arm64 image with Compose 2.34.0. Quayline ran natively with Homebrew Compose 5.1.4 over a Unix socket. Neither implementation used an emulated engine. The original has its own Node server, login, settings database, agent protocol and PTY log followers. These differences affect both resource use and latency.

The [Dockge browser view](dockge.png) and [Quayline view](project.png) were exercised on the same qlsignal project. The [UI checks](ui.txt) cover creation, edit, validation, deployment, status, restart, pull/apply, log visibility, stop, disk reload, stale write and API denials. The update used an existing public image tag. It verified pull and apply, without forcing a different registry digest.

## Conflict graph

The generated corpus contains ten groups of ten single-service projects. Each group includes a duplicate loopback port, two writers on one guest bind path, two writers on one named volume, two owners of the same network with different Compose keys and a pair of intentional external and read-only consumers. Most services also share one provisioned external network. All 100 files normalized. Each launched project was checked while earlier projects remained present.

The first fixture design created a separate default network for each unrelated stack. Docker exhausted its address pools beginning at project 40. [That run](pool-exhaustion.tsv) had 44 successes and 56 failures. It was excluded. The corrected corpus uses a provisioned external default for the port and storage cases, preserving the ten conflicting network pairs. No daemon setting was changed.

[Launch observations](launch.tsv) and [the graph](graph.json) were checked by [independent fixture assertions](../../bench/proof.blood). See [machine-readable metrics](accuracy.tsv).

| Target | TP | FP | FN | Precision | Recall |
|---|---:|---:|---:|---:|---:|
| Planted resource ownership and write conflicts | 40 | 0 | 0 | 100% | 100% |
| Predicted launch blockers | 20 | 0 | 0 | 100% | 100% |

80 projects started. Docker rejected ten ports as allocated and ten networks for incorrect labels. Docker permitted all 20 dual-writer pairs. Inspection confirmed the same writable mount sources. The test did not demonstrate data corruption. Treating every resource warning as a launch failure would give 50% precision. No conflict was reported for the intentional sharing. This corpus does not measure performance on arbitrary third-party Compose files.

## Measurement boundaries

- The measurement lock serializes participating sessions during timing. Runs alternate which product goes first. Run 0 warms both implementations. Four retained launches per product each include an untimed warm sequence and two measured cycles. The VM, image layers, browser installation and stack files are warm. Usable time starts before process or container start and ends with authenticated discovery of the same three names. It includes authentication and serving the application, excluding browser paint and VM boot.
- A persistent Node adapter exposes the real Socket.IO and HTTP protocols over identical local pipes. Blood times the requests. Discovery waits for a list event, not just Dockge's acknowledgment. Open verifies identical YAML. Status checks pulse is running. Lifecycle calls require success. Timed operations exclude operator confirmation delays. Stack pull/update is verified separately because upstream registry response time and image freshness are not controlled.
- Logs means retrieving a tail that contains the expected ready marker after opening a project. Dockge can serve the retained terminal buffer. Quayline runs Compose logs for a fresh snapshot. This is a matched marker lookup, not a benchmark of streaming freshness, byte throughput, identical terminal history or time to first new event. The services also differ in extra list metadata, daemon queries, health information and safety checks.
- Host RAM sums RSS in the process tree rooted at the Blood executable. Linux RAM sums resident pages across all processes in the Dockge cgroup. These include required Compose helpers and PTYs where observed. Shared pages may be counted repeatedly, and sampling can miss short peaks. Guest cgroup bytes are also captured separately. The open-project idle intervals follow a verified start. Browser measurements use the same headless Chromium executable on a live project, outside API timings. The VM host component sums VZ and the profile's host agent. Guest used memory includes the container and Linux. VM, container and browser measures must not be added indiscriminately.
- All reported distributions use nearest rank. With eight task samples and four starts, p95 is the observed maximum. The ratios use unrounded medians. Throughput is the reciprocal of median single-operation time or 100 divided by scan time, without concurrent clients. Clock and load variation, polling, virtualization, cache state and small sample counts limit generalization.

## Paired observations

[Raw timings and independent inspections](times.tsv) · [Statistics at full precision](summary.tsv) · [Run log and load](run.log) · [Guest samples](guest.tsv) · [Before](before.txt) · [After](after.txt)

Each latency cell is p50 / p95 in milliseconds. A ratio above 1 favors Quayline. The rate column shows Dockge / Quayline operations per second derived from the median, rounded for display.

| Operation | Dockge ms | Quayline ms | Dockge ÷ Quayline | Rate |
|---|---:|---:|---:|---:|
| Startup through authenticated list | 753.546 / 778.495 | 58.596 / 71.137 | 12.8600× | 1.33 / 17.07 |
| Discover three projects | 35.231 / 48.122 | 13.861 / 22.996 | 2.5417× | 28.38 / 72.14 |
| Open identical file | 2.579 / 4.348 | 0.766 / 0.949 | 3.3668× | 387.75 / 1,305.48 |
| Running service status | 31.667 / 38.856 | 20.269 / 28.692 | 1.5623× | 31.58 / 49.34 |
| Start stopped project | 142.601 / 172.844 | 126.866 / 136.389 | 1.1240× | 7.01 / 7.88 |
| Restart running project | 1,174.289 / 1,200.635 | 1,186.322 / 1,194.689 | 0.9899× | 0.852 / 0.843 |
| Stop running project | 1,112.990 / 1,139.423 | 1,112.900 / 1,208.588 | 1.0001× | 0.898 / 0.899 |
| Log marker | 0.734 / 0.843 | 20.000 / 21.725 | 0.0367× | 1,362.40 / 50.00 |

All 16 retained log lookups returned ready. Dockge missed it once in an excluded warmup (ref4). The buffered path was 27.25× faster for this task. Keep this distinction when choosing a product for intensive log viewing. Restart lost 1.02% at the median. Stop was effectively tied at the median and slower at p95. The fixture runs a shell loop with a one-second stop grace period. Termination dominated both timings. The final stopped test container had exit code 137, consistent with forced termination after the grace period. A successful stop here means stopped state, not graceful application shutdown. All retained starts and restarts were inspected as running with new start timestamps, and all stops as no longer running.

### Memory

| Metric in MiB | Dockge | Quayline | Change |
|---|---:|---:|---:|
| Manager tree RSS, idle p50 | 309.07 | 2.67 | −99.14% |
| Tree RSS, median of run peaks | 435.59 | 46.09 | −89.42% |
| Tree RSS, largest observation | 448.42 | 49.23 | −89.02% |
| Guest used RAM during idle, p50 | 629.21 | 439.99 | −30.07% |
| Host VM processes during idle, p50 | 953.84 | 963.27 | +0.99% |
| Chromium tree, project open p50 | 390.84 | 341.80 | −12.55% |
| Chromium tree, largest observation | 391.42 | 342.30 | −12.55% |

The low native idle RSS excludes the engine and browser. It is not a whole-machine saving. Dockge keeps log followers active even between requests. Quayline starts short-lived helpers for visible page refreshes. The separate 3.5-second Chromium samples are one session per product and include browser descendants. The API timing clients and independent observers are excluded. Host samples are about 30 ms apart and guest samples about 38 ms. The run log records transient process files vanishing twice during sampling and the reference cgroup disappearing at teardown. Those samples can undercount live RSS. The largest observed reference cgroup memory.peak was 198.13 MiB. Cgroup charging counts shared pages differently from summing process RSS. Browser, guest and virtual machine figures describe overlapping or separately sampled costs.

### Storage

Docker reported a 920,080,384-byte reference root filesystem including a 258,048-byte writable layer. The registry image size field was 257,969,899 bytes. The Quayline executable was 837,317 bytes. Including both required Homebrew CLI binaries (27,626,418 and 27,678,578 bytes) gives 56,142,313 bytes, **93.8981% less** than the reference root filesystem. With both already installed, the incremental binary alone is 99.9090% smaller. These are logical footprints with different packaging and filesystem accounting. The Docker daemon, shared VM, OS, browser and BusyBox image are common prerequisites. No source checkout, compiler caches, npm packages, screenshots or benchmarking tools are included in installed sizes.

The three host Compose files occupied 12 KiB in total and kept identical SHA-256 hashes. The 8 KiB private client configuration was unchanged. Quayline has no persistent application database. Dockge's data volume remained at 48 KiB, stacks at 28 KiB and writable layer at 258,048 bytes. Its own Docker JSON log grew from 32 to 52 KiB (+20 KiB, +62.5%). Across both arms the guest Docker filesystem grew by 24 KiB used. Sparse VM allocations grew by 4,840 KiB combined. This latter growth cannot be assigned to either product.

### Optimization history

1. The CLI originally normalized each project serially. The release retains this mode for constrained environments. Four concurrent normalizers produced byte-identical JSON. In the retained paired scans the serial p50 / p95 was 1,540.047 / 2,019.563 ms. The four-worker result was 536.600 / 587.450 ms, or 2.8700× faster. Throughput rose from 64.93 to 186.36 projects/s. Median sampled tree peaks including Compose rose from 32.22 to 117.95 MiB (+266.10%). Neither run uses a disk model cache. Dockge has no matching preflight, so these comparisons are internal.
2. The [pilot](pilot/times.tsv) measured a 3.213 ms median Quayline file open. The socket loop slept for 2 ms while waiting for bytes. Replacing that check with Blood readiness polling reduced observed file-open time to 0.766 ms (4.19×). The pilot used a different run window and its separate SSH connection stalled until late in the run. It supplies no valid paired RAM comparison. The final run reused the VM SSH connection, waited for a live guest sample before starting, repeated both implementations and reran the UI and correctness checks.
