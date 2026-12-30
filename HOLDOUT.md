# Quayline on public Compose projects

**The synthetic results substantially overstate compatibility.** Both managers found all 209 projects. Dockge opened and saved 209 unchanged files. Quayline opened three and accepted zero saves. In the launch panel, eight projects reached readiness with Dockge and one with Quayline after isolation changes alone. The narrow Blood policy explains most of the gap.

[Protocol](results/holdout/PROTOCOL.md) · [Source index](results/holdout/sources.tsv) · [Frozen hashes](results/holdout/freeze.sha256) · [Reproduction](bench/HOLDOUT.md) · [Raw API results for Quayline](results/holdout/app.tsv) and [Dockge](results/holdout/ref.tsv)

## What was held out

The set was fixed before testing either manager on it. The [time record](results/holdout/frozen.utc) and manifest cover the binary, all product sources, official Dockge image, source index, live candidates and protocol. The manifest SHA-256 was `83aa699fe196934f296500f6fb509391d67c06710235b161c82d6d18e5cffb79`. The Quayline release SHA-256 was `7f7c71d31def3cc06464cce77fef3b1b690966545b2f10a741a7cf88de5bd8bd`, as in the [prior synthetic study](results/before.txt). Neither manager was tuned or rebuilt for the holdout.

The corpus covers ten application and library repositories, 157 [Haxxnet community deployment templates](https://github.com/Haxxnet/Compose-Examples/tree/73a65a318a1cb02a3aa4bfc3ecc33006604192d7/examples), 39 [Docker samples](https://github.com/docker/awesome-compose/tree/2fee7d3e736cd8a6576bdbc8ac8b85508b5f5959) and three Spring guides. Upstream projects include [Immich](https://github.com/immich-app/immich/blob/9fb8ce76f51f86d7d84e876dc7628e8fc3f00278/docker/docker-compose.yml), [Linkding](https://github.com/sissbruecker/linkding/blob/33a9c58f57225a81d820ebd47bae653264fcbc59/docker-compose.yml) and [Paperless-ngx](https://github.com/paperless-ngx/paperless-ngx/blob/63f3258b67a5eaebe405d8bbefd3f1ecdda133d5/docker/compose/docker-compose.postgres.yml). Each entry has its own source commit, path and SHA-256. The benchmark uses external manifests and real service images with fresh, disposable storage. It includes no private deployments, historical production data or production traffic. One collection accounts for most files. The sample is useful for finding counterexamples, with limited power to estimate real-world prevalence.

## Unchanged file compatibility

For test isolation, each file was staged under a qlh-prefixed project directory as compose.yaml. The bytes stayed identical. Directory naming conventions, alternative filename discovery and companion-file setup are outside this check. Both managers had to return the same source bytes and acknowledge a same-content save through their real APIs. The [post-test disk audit](results/holdout/persisted.tsv) matched every hash.

| Cohort | Files found by both | Dockge opened / saved | Quayline opened / saved | Dockge Compose config passed |
|---|---:|---:|---:|---:|
| Application and library repositories | 10 | 10 / 10 | 0 / 0 | 7 |
| Community templates | 157 | 157 / 157 | 1 / 0 | 143 |
| Docker samples | 39 | 39 / 39 | 1 / 0 | 38 |
| Spring guides | 3 | 3 / 3 | 1 / 0 | 3 |
| **All** | **209** | **209 / 209** | **3 / 0** | **191** |

Dockge [checks YAML on save](https://github.com/louislam/dockge/blob/bac498f97ffc33f7ffb2380bd68493de0719f4dd/backend/stack.ts#L115-L132). Its bundled Compose 2.34.0 accepted 191 files under a separate config check. Eleven needed missing inputs and seven reported variable-related failures. A successful config check does not establish launch success. Companion files and project-specific variables could change those outcomes.

Quayline applies [source restrictions](engine/model.blood) even to read-only open. Its sensitive-content filter rejected 191 files, blocked fields accounted for 12 and restricted YAML syntax for three. The other three opened but failed the normalized launch policy when saving. These were Portainer, transfer.zip and the Spring Redis guide. The filter checks words such as environment and symbols such as @ anywhere in the text. In [22 cases](results/holdout/denials.tsv) the only matches appeared in full-line comments. This diagnoses the first refusal only. Additional checks may still reject the same file. The matching counts of 191 on each side refer to different tests.

## Launch panel

The [ten preselected projects](results/holdout/panel.tsv) use real published images. They were selected for safe execution and variety after manual source inspection. Raw third-party projects were never blindly launched. For the primary deployment test, both managers received the same [isolated copies](results/holdout/staged.sha256). These use unique loopback ports, scoped container names, fresh named volumes in place of configurable host data paths and an empty env file for Linkding. All required services had to run, report the expected image IDs and pass an HTTP or service probe. Each candidate ran alone, so a refusal elsewhere in the workspace could not cause a cross-project denial.

| Project | Dockge | Quayline | Separately modified copy |
|---|---|---|---|
| [Spring Redis](https://github.com/spring-guides/gs-messaging-redis/blob/e5cfc4826a339c159213350a35280e344c3419e3/complete/compose.yaml) | PONG | PONG | — |
| IT-Tools | HTTP 200 | Refused on open | Both HTTP 200 |
| OpenSpeedTest | HTTP 200 | Refused on open | Both HTTP 200 |
| Memos | Image missing | Image missing | Image missing |
| Beszel | HTTP 200 | Refused on open | Both HTTP 200 |
| Apache Answer | HTTP 302 | Refused on open | Both HTTP 302 |
| Linkding | HTTP 302 | Refused on open | — |
| Spring RabbitMQ | Exited, probe timeout | Refused on open | — |
| WordPress and MariaDB | HTTP 302 | Refused on open | — |
| Gitea and Postgres | HTTP 200 | Refused on open | — |

[Launch records](results/holdout/panel-results.tsv) · [Image digests](results/holdout/images.tsv) · [Registry failures](results/holdout/image-errors.txt)

The denominator includes the unavailable Memos image. Excluding it gives 8/9 ready in Dockge and 1/9 in Quayline. The pinned Memos manifest requested neosmemo/memos:latest. The registry returned not found on two attempts. No replacement image was used. Dockge acknowledged the RabbitMQ start, but [inspection after the 35-second probe](results/holdout/checks/qlb207.tsv) found a stopped container. The HTTP checks accept 2xx and 3xx responses, including setup screens and redirects. They do not exercise sign-in, writes or long-term database durability.

The optional portability arm removes comments, explicit container names, hostnames, restart policies and redundant expose declarations on five named community templates. The [Blood fixture code](bench/field-fixture.blood) leaves their services, images and application options in place. These edits change deployment behavior. They do not count toward unchanged compatibility. Both managers passed four of five in this arm. No original multi-service deployment was eligible for matched speed comparisons.

### RabbitMQ sensitivity check

The frozen result remains a timeout. A separate retry stayed up for six seconds. Four further [untimed, clean deployments](results/holdout/rabbit-followup.tsv) used the same pinned image and Dockge start request. We varied only the delay before the first diagnostics command. Both immediate probes coincided with RabbitMQ prelaunch failure and exit code 1. Both delayed probes passed at six seconds and again after nine seconds. The probe itself appears to interfere with startup. The experiment cannot assign this failure to Dockge. With delayed verification, nine distinct applications demonstrated startup under Dockge across the initial and follow-up runs. This does not replace the original 8/10 score. Quayline still rejected the RabbitMQ file before deployment.

## Measured performance

All 48 retained manager sessions completed. The matched deployment results cover one isolated Redis guide and four edited community templates. There are four retained pairs per workload, with 200 independent container inspections. The following tables give Dockge first, then Quayline. Time change is relative to Dockge. Lower is better.

### Catalog of 209 unmodified files

| Task | Dockge p50 / p95 ms | Quayline p50 / p95 ms | Speedup | Time change |
|---|---:|---:|---:|---:|
| Startup through discovery | 653.434 / 723.554 | 90.691 / 102.510 | 7.205× | -86.12% |
| Subsequent list | 1.013 / 1.137 | 23.909 / 29.783 | 0.042× | 2260.22% |
| Open one of the three supported files | 3.609 / 5.573 | 3.104 / 3.762 | 1.163× | -13.99% |

Initial discovery was fast in Quayline, but repeated list responses took 23.6 times as long. Dockge can return an asynchronous list event while Quayline scans the files again. The open comparison excludes 206 incompatible files. Quayline’s fast rejections do not count as successful opens.

### Redis with only port isolation

| Task | Dockge p50 / p95 ms | Quayline p50 / p95 ms | Speedup | Time change |
|---|---:|---:|---:|---:|
| Startup through discovery | 598.873 / 606.950 | 49.028 / 51.544 | 12.215× | -91.81% |
| Create | 158.953 / 171.284 | 131.727 / 136.449 | 1.207× | -17.13% |
| Create to PONG | 192.389 / 202.956 | 153.380 / 161.368 | 1.254× | -20.28% |
| Start | 100.167 / 105.945 | 104.570 / 112.861 | 0.958× | 4.40% |
| Start to PONG | 136.526 / 143.305 | 129.747 / 136.204 | 1.052× | -4.97% |
| Status | 30.297 / 32.351 | 23.487 / 25.931 | 1.290× | -22.48% |
| First log read | 1.570 / 1.589 | 1.038 / 1.056 | 1.513× | -33.89% |
| Repeated log read | 0.585 / 0.700 | 0.366 / 0.579 | 1.598× | -37.44% |
| Restart | 242.209 / 263.524 | 167.767 / 184.714 | 1.444× | -30.73% |
| Restart to PONG | 271.347 / 311.776 | 191.263 / 209.184 | 1.419× | -29.51% |
| Stop | 124.032 / 134.887 | 137.242 / 142.005 | 0.904× | 10.65% |

The individual Start acknowledgement took 4.40% longer in Quayline. Start through the first PONG was 4.97% faster. The latter includes the cost and scheduling of the independent Docker exec probe. Stop was 10.65% slower. Restart improved 30.73%. These results do not support a blanket lifecycle speedup.

### Portability experiment only

Each cell is Dockge / Quayline median milliseconds. Full p95, rates, ranges and relative changes are in [summary.tsv](results/holdout/summary.tsv).

| Edited project | Start | Restart | Stop | Status | First log |
|---|---:|---:|---:|---:|---:|
| IT-Tools | 107.505 / 100.222 | 166.350 / 169.984 | 123.732 / 111.290 | 30.838 / 22.138 | 1.626 / 0.982 |
| OpenSpeedTest | 124.047 / 120.986 | 10214.397 / 10185.244 | 10138.786 / 10128.422 | 31.562 / 25.615 | 1.863 / 0.916 |
| Beszel | 100.431 / 97.174 | 162.914 / 152.123 | 101.601 / 95.546 | 29.688 / 21.293 | 1.687 / 0.991 |
| Apache Answer | 98.389 / 95.599 | 10157.148 / 10157.292 | 10104.996 / 10098.159 | 27.193 / 20.470 | 1.756 / 0.905 |

Quayline’s median start and stop were lower on these four edited projects. Restart was slower on IT-Tools and nearly identical on Answer. Shutdown delays around ten seconds dominated OpenSpeedTest and Answer. The log read advantage held across all five workloads.

### Fallback and memory

The [backend counts](results/holdout/account.tsv) show **60/60 repeat lifecycle requests fell back to Compose**. This includes 20 starts, 20 restarts and 20 final stops. The 20 creations always require Compose. All 20 preparatory stops used it too. No direct Engine action ran. The [eligibility rules](engine/lifecycle.blood) exclude latest or implicit tags, registry paths with a slash and deployments with mounts. Every matched deployment had at least one disqualifying property. The synthetic tagged BusyBox workload exercised a different path.

Quayline returned a live service record for 20 first reads and 100 repeated reads, with **0/120 snapshot fallbacks**. Dockge returned 120/120 terminal records. Both returned a running status for 20/20 checks. Denied and unavailable deployments never reached these operations and are outside the denominators.

Median sampled manager RSS in MiB, including helpers. Each session peak is computed separately before taking the median.

| Workload | Idle Dockge / Quayline | Session peak Dockge / Quayline | Peak change |
|---|---:|---:|---:|
| Catalog | 242.16 / 3.23 | 374.32 / 28.81 | -92.30% |
| Redis | 313.23 / 2.80 | 383.69 / 34.31 | -91.06% |
| IT-Tools | 313.66 / 2.88 | 384.37 / 34.45 | -91.04% |
| OpenSpeedTest | 284.31 / 2.83 | 445.49 / 34.39 | -92.28% |
| Beszel | 313.58 / 2.80 | 384.30 / 34.70 | -90.97% |
| Apache Answer | 277.85 / 2.81 | 416.82 / 34.63 | -91.69% |

Quayline retained its manager memory advantage even on the Compose path. For Redis the medians were 99.11% lower at idle and 91.06% lower at peak. The shared VM, application containers and image cache still consume memory and disk. The [before](results/holdout/before.txt) and [after](results/holdout/after.txt) inventories show a 152 KiB increase in shared guest filesystem use and 5,364 KiB growth in sparse VM allocation across the paired experiment. These are shared totals. The base ql-reference inventory entry is the prior stopped comparison container. Each measured controller used a separate instance of the identical image.

## How to read the comparisons

The [measured machine](results/holdout/before.txt) was an Apple M5 with 10 CPU cores, 24 GiB RAM and macOS 27.2.1. Both products controlled Docker 29.5.2 in one no-mount Colima VM with two vCPUs and 3 GiB configured memory. The frozen native Blood executable uses Compose 5.1.4. The official [Dockge 1.5.0 image](results/holdout/versions.txt) uses Compose 2.34.0 in the guest. Dockge includes accounts, a database, terminal followers and an agent protocol. Quayline has a narrower local policy. The reported differences include client protocol and packaging effects.

- The shared advisory lock covered paired performance measurements. Product order alternated within five pairs per case. The first pair was discarded for warmup. A new manager session and clean workload namespace were used for each arm. The VM, images and initialized Dockge authentication database were warm. Trials for the raw catalog used all 209 files for discovery, then the three files both managers could open. Deployment trials used one project at a time.
- [Blood](bench/field-run.blood) measured authenticated HTTP or Socket.IO requests through a persistent local [client](bench/field-wire.mjs). Startup ends at the first matching project list. A repeated list measures the next matching list response. Dockge emits asynchronous list events, so the adapter cannot prove the age of each response. Quayline checks declared conflicts during list. No browser rendering was timed.
- Initial creation required real Compose up, a readiness check and an independent inspection. A preparatory stop left the service available for the timed start. Then came status, one log lookup, five repeated reads, restart and final stop. The status check accepts Docker running and the corresponding Dockge running or health state. A log success requires a nonempty service-prefixed record, without requiring identical text, byte counts or initial history. A snapshot counts as a fallback even when it succeeds.
- Start and restart API latency ends at acknowledgement. Ready rows continue to the first successful probe, with up to 35 seconds of retries at 250 ms intervals plus probe execution time. Port forwarding can affect readiness. Inspection outside those measurements checks the expected service count, image IDs, running state, start timestamps and restart count. It requires the same container across subsequent operations and a new start timestamp on every start and restart. Automatic restarts disqualify the run. Service execution uses upstream defaults including shutdown timeouts.
- The [Blood summaries](bench/field-report.blood) use complete pairs with matching operation success and nearest-rank percentiles. Four retained observations per action make p95 the observed maximum. Repeated reads share a session. Small timing differences are descriptive. The [route counts](results/holdout/account.tsv) retain individual attempts including errors. No single pooled speedup weights the four edited projects against the sole primary match.
- Memory is sampled resident set size, including observed descendants and Compose helpers. Host sampling uses the native manager PID. The guest sampler reads the Dockge container cgroup. Idle is measured for 850 ms after start and before status. Session peak covers startup through final inspection. The reported median uses one value per session. Shared pages may count more than once and short-lived helpers can be missed. VM allocation, service containers, browser, test client and sampler are outside the manager measurements. See the [raw samples](results/holdout/samples/) and [load log](results/holdout/run.log).
- This cohort does not provide labeled cross-project collisions. The earlier synthetic precision and recall results remain specific to the generated corpus. None of these trials establish reliability on arbitrary private deployments.

The [reproduction instructions](bench/HOLDOUT.md) include build, retrieval, image checks, release verification, scripts and cleanup. See [implementation decisions](DECISIONS.md) for the narrow non-Blood dependencies. The historical [synthetic comparison](BENCHMARK.md) remains available for regression testing.

## Verification and cleanup

The [release hashes](results/holdout/verified.txt) matched after the run. All [12 product tests and five harness tests](results/holdout/validation.txt) passed. The staged manifests and report were regenerated and compared byte for byte. The [cleanup record](results/holdout/cleanup.txt) shows the two pre-existing stopped containers and 13 original volumes remained. Temporary workloads, the comparison managers, their network and database were removed. Eleven new public image manifests remain cached for replay in the stopped VM. Docker’s image storage total increased from 1.184 to 5.364 GB. The default desktop-linux context stayed selected.
