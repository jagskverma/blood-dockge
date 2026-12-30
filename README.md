# Quayline

Quayline manages local Compose files on one disposable Docker engine. The UI, HTTP server, Compose model, conflict graph, lifecycle checks, tests and benchmark runner are in Blood. [Decisions and dependencies](DECISIONS.md) · [Public holdout](HOLDOUT.md) · [Synthetic measurements](BENCHMARK.md) · [Reproduction](bench/README.md)

**Compatibility limit.** This release contains the frozen [holdout implementation](results/holdout/freeze.sha256). Of 209 unchanged Compose files it discovered all, opened three and accepted zero saves. Use it with simple projects on an isolated test engine. See the [measured limitations](HOLDOUT.md) before running it.

![Quayline project view](results/project.png)

## Build and run

Tested on Apple Silicon with Blood 0.0.25 (store e480e909), Homebrew Docker 29.5.3, docker-compose 5.1.4 and Colima 0.10.3. The code uses the Homebrew ARM paths. The launcher uses Blood from PATH. Run from dockge/.

```sh
./quay build
# First installation only, when there is no quay profile
./quay init
# Use this instead of init after stopping the pinned VM
./quay resume
./quay serve
```

Open the private URL printed in the terminal. The token is in the URL fragment. Keep that URL private. Ctrl+C ends the UI server. Run `colima stop quay` to suspend only the dedicated profile. The launcher never selects a new default Docker context.

The normal workspace is `.lab/projects`. Choose **New project**, enter a name such as `qlworker`, and validate the included BusyBox example. Save it, then choose Start. Containers keep running when the UI closes. Pull & update pulls the image and applies the file, including starting a stopped service. Save alone does not deploy. Refresh reloads disk state. The visible page refreshes status and logs every three seconds. Turn Follow off to pause display updates. The manager can still collect logs while status refreshes continue.

### Start, restart and stop

Discovery runs a preflight scan when the workspace fits within the 256-project model cache. A ⚠ beside a project means Preflight found a conflict or validation error. This brings part of the first Start cost forward to discovery. Larger workspaces skip the list warnings. Use Preflight for details. A missing warning does not authorize a change.

The first Start in each server session runs Compose up. Quayline keeps a record of the most recent eligible deployment in memory. A subsequent action can use Docker Engine API v1.47 directly if the file, revision, container, Compose ownership, image and network still match. The shortcut supports one unscaled service, a simple local image name with an explicit non-latest tag, one network and no mounts. Start also checks the current image tag and bridge network ID. Edits, creation, multiple services and updates use Compose. Switching deployments can evict the record. The manager never retries a failed Engine action with Compose. Refresh status before retrying.

Each lifecycle request still requires confirmation and a current file revision. Quayline checks the pinned daemon and rereads the file before dispatch. Start, restart and update rerun cross-project preflight. Stop still checks the target policy and remains available if another project declares a conflict. The Engine uses the configured stop timeout. A long shutdown can therefore dominate restart and stop times. See the [measured results and test scope](BENCHMARK.md).

### Live logs

Status identifies running containers by full ID. Quayline follows stdout and stderr directly on the VM Unix socket for up to eight running containers in one selected project. It retains up to 100 lines or 64 KiB of redacted text per container, grouped by container. Order is preserved within each stream. The UI does not merge messages by timestamp across containers. The manager closes subscriptions when you change projects, save, run a lifecycle action, open Preflight, lose a stream or go 15 seconds without a status refresh. Pausing the display does not stop the container.

A read before status, a stopped or larger project, an unsupported log format, or a disconnected stream uses a fresh Compose snapshot. Those reads can still take tens of milliseconds. The fast path needs Docker Engine API v1.47 with the multiplexed stream format. The [benchmark](BENCHMARK.md) separates the first lookup after status from repeated reads and includes the cost of subscription setup.

Use `./quay demo` for the separate three-project comparison workspace after the [fixture setup](bench/README.md). Only one server can bind port 49371. Never run the benchmark against the normal workspace. The two workspaces use the same engine. Reserve qlcase*, qlshared, qlcache*, qllane*, qlsignal, qlledger, qlrelay, qltailprobe, qlcycleprobe and qlclash for the fixtures. Only run one workspace at a time. Use a clean test engine for the benchmark.

## Read-only preflight

```sh
./quay scan /absolute/path/to/projects > graph.json
```

The CLI discovers direct child directories with a compose.yaml. It reads files and invokes Compose config with an empty environment file. No running engine is needed. It emits projects, claims, edges and errors as JSON. Exit 0 means clean, 1 means findings and 2 means an invalid or empty input. Treat any unexpected exit as an infrastructure failure. The serial reference path is `QUAY_SERIAL=1 ./quay scan DIR`. Default scans normalize four files at a time. The interactive server reuses normalized models keyed by project name and full file content in memory.

![Preflight example](results/graph.png)

Each edge identifies both project/service owners. Ports intersect by host address, wildcard and transport. Read-only consumers do not count as competing writers. Bind paths use lexical normalization and directory containment. Volume and network identity comes from the resolved engine name. Shared external networks are allowed. A managed network with conflicting logical labels is a blocker. Other ownership overlap and two writers are risks. The UI conservatively blocks either severity even when the other project is stopped. Stop remains available for a valid saved project. Fix a finding by selecting an endpoint, saving the change and running Preflight again.

The graph covers declared resources across this directory. It does not inspect unrelated host listeners, unmanaged containers, IPAM overlap, filesystem aliases, application locking, image behavior, equivalent IPv6 spellings, ranges or dynamic ports. A clean graph cannot guarantee a successful launch. Files with unsupported syntax can make the scan incomplete. The CLI can inspect ordinary project names and non-loopback ports even when the UI would refuse to deploy them.

## Supported scope and safeguards

| Journey | Quayline | Difference from Dockge 1.5.0 |
|---|---|---|
| Discover and inspect | Direct children, compose.yaml, selected service state, images, ports | No other filenames, unmanaged adoption or agent aggregation |
| Create and edit | Block YAML, server-side Compose validation, revision checks, atomic rename | No visual service builder, environment editor, Docker run conversion or registry credentials |
| Lifecycle | Start/apply, stop, restart, pull/apply with confirmation | No delete, pruning, orphan removal, build, remote targets or console |
| Logs | Bounded live stdout/stderr tails, Compose fallback, polling and pause | No permanent PTY or interactive shell |
| Preflight | Cross-project ownership, remediation links, CI JSON | Additional feature |
| Access | Single operator with a random session token on loopback | No user accounts, TLS, remote clients or multi-agent control |

- This is for **trusted, synthetic projects on an isolated VM**. Do not put real secrets in files, commands, images or logs. The editor shows source to the authenticated operator. Sensitive keyword rejection and whole-line redaction are heuristics. They cannot recognize arbitrary secrets. No telemetry, external assets or saved application logs.
- The product uses the dedicated Unix socket, verifies the pinned daemon ID and name on startup and before lifecycle mutations, and sends eligible requests over that socket. Compose runs with a fixed executable path and argument list. No socket proxy, no TCP Docker daemon. The UI checks the exact loopback host, origin and token for every API request. Do not forward either web port. The comparison container alone receives the VM socket. It has its own bridge and loopback publication.
- Use lowercase names of up to 52 characters, digits, underscore and dash. Managed names start with ql. Use block YAML with simple unquoted keys, image, command, stop_grace_period, loopback ports above 1023, ql-prefixed volumes and bridge networks. Binds must be under /tmp/quayline/ inside the guest. Flow syntax, interpolation, extra files, builds, privileged settings, environment variables and many Compose extensions are intentionally rejected. Files are limited to 64 KiB. A few strict lexical checks also reject harmless text. The editor validates the draft before saving and checks for concurrent changes. Do not let untrusted processes write to the workspace or guest mount tree. These checks do not provide race-free filesystem isolation.
- The HTTP loop handles one request at a time. A pull or long Compose command can delay refresh. UI status reflects the selected project. Refresh the sidebar to see changes made outside Quayline. The process timeout is 90 seconds per invocation. The Compose fallback can still use considerable memory for very large lines. The system does not sandbox arbitrary images or enforce guest egress restrictions.
- The product is independent of the upstream source, container, Node, Chromium, Python and benchmark files. The installed binary requires Docker and Compose, a private Docker config and the pin for serving. See [the source audit](DECISIONS.md).

## Release verification

Using the system Apple toolchain with Blood 0.0.25 reproduced the [frozen binary and source hashes](results/holdout/freeze.sha256). All 12 product tests and five harness tests passed. The saved times, panel outcomes, route counts and denial classifications reproduced the reported tables. A different compiler or linker selection can change the binary. See the [replay procedure](bench/HOLDOUT.md).

The public benchmark logs use generic local paths and host names. The timing and memory samples are unchanged.
