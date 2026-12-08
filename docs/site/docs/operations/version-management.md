# Tool Version Management

The images bundle a shared layer of build, lint, and security tools. This page
explains **how those tool versions are managed** — the pinning philosophy, the
lifecycle every pin follows, the generated catalog and its CI gate, the daily
leading-edge bumper, and the exposure report that flags pins due for
re-evaluation.

It is the operator-facing companion to the container-pinning design (epic
[vergil-project/.github#155](https://github.com/vergil-project/.github/issues/155)).
The authoritative, always-current list of what is pinned and why is the
generated catalog:
[`docker/pins/CATALOG.md`](https://github.com/vergil-project/vergil-containers/blob/develop/docker/pins/CATALOG.md).
This page is doctrine; the catalog is data.

## Pinning philosophy

A pinned version with no management process is a permanent, silently-drifting
freeze — it slides from the leading edge to the trailing edge and can carry a
known CVE indefinitely because nothing is watching it. The doctrine exists to
make every pin **re-evaluable** and to keep pins rare:

1. **Default is unpinned.** Tools float on each product's leading edge.
2. **A pin is a reaction, never a default** — a reaction to being unable to
   stay on the leading edge because a release breaks us.
3. **Every pin carries a written justification** — held because of release X,
   for reason Y.
4. **Least-specific pin that solves the problem** — pin `1.x`, not the exact
   patch, when that is enough.
5. **When in doubt, set it free** — unpin, see what breaks, then pin only the
   specific culprit at the least-specific working constraint.
6. **A pin is anchored to the release that induced it and carries a
   re-evaluation trigger — never permanence.** Every pin records the specific
   upstream release whose problem caused it. The pin is valid *only while that
   release is the leading edge*; the moment the leading edge moves past the
   inducing release, the pin is automatically **due for re-evaluation**. The
   trigger ("has the leading edge moved past the inducing release?") is always
   deterministic and observable, even when the underlying problem is not. This
   is what kills permanent pins structurally.

## Two axes of change

Two independent things move in these images, and they recover differently:

- **Axis A — container structure** (Dockerfiles, tool inventory). Source-
  controlled; moves as a step function through GitFlow (`develop → main` =
  `dev → prod`). Rollback is a source revert / re-release.
- **Axis B — dependency versions** (whatever floats in at each nightly build,
  within pin constraints). A continuous target; a bad leading-edge release is
  an Axis-B problem. Rollback is an **artifact-digest repoint**, not a rebuild —
  a source rebuild would merely re-float the same broken version. See
  [Image Rollback (Repoint)](rollback.md).

Version management is the discipline that governs Axis B.

## Pin states

Each pin entry in
[`docker/pins/pins.yml`](https://github.com/vergil-project/vergil-containers/blob/develop/docker/pins/pins.yml)
carries an explicit **state** — never a commented-out line, so the metadata
stays structured:

| State | Enforced? | Meaning |
| --- | --- | --- |
| **active** | Yes | A Tenet-6 break-hold: a specific upstream release broke us; the constraint applies and names its `inducing_release`. |
| **under-evaluation** | No (floats) | Retained with full metadata and a scheduled follow-up issue. The observe phase for a non-deterministic / stability pin. |
| **freed** | No | Removed; the tool floats with no record needed (the entry is deleted). |
| **auto-managed** | Yes (as source pin) | Pinned in source for reproducibility, but floated to the newest upstream release daily by the bumper (below). `inducing_release` is null — not a break-hold. |

## The generated catalog and its CI gate

The catalog is **generated, never hand-maintained** — the founding problem was
exactly a hand-edited version list drifting from the code (`CLAUDE.md` once said
`uv 0.11.13` while the image shipped a newer one). The pipeline:

- Version *facts* are extracted from the Dockerfile templates and fragments —
  the single source of truth (`docker/pins/extract_pins.py`).
- *Justifications* live in the keyed `pins.yml` (schema per pin: `constraint`,
  `inducing_release`, `deterministic`, `reason`, `state`, `tracking_issue`).
- `docker/pins/generate_catalog.py` joins them into the human-readable
  `CATALOG.md`.

A **CI gate** (`docker/pins/check_pins.py`, run by `scripts/bin/validate-custom`
as PR CI's `quality / custom` check) fails the build if
any exact-pinned tool lacks a `pins.yml` justification, if a `pins.yml` entry no
longer pins anything, or if an entry declares an unknown state. **A new pin
cannot merge undocumented.** A companion `generate_catalog.py --check` fails if
`CATALOG.md` is stale relative to the templates and `pins.yml`.

## Auto-managed tools and the daily bumper

Most package-manager tools (installed via `npm`, `pip`, `uv`, `go install`,
`cargo`) were **freed** in the pin audit: dropping the version token lets them
resolve latest at build time, so they float cleanly and need no entry. The Rust
validation tools are the exception: epic
[vergil-project/.github#1165](https://github.com/vergil-project/.github/issues/1165)
pinned them again, reversing the #418 free for them, so an upstream release
cannot change a repo's validation verdict without a pinned source change.

Thirteen tools install from a **binary release download** whose URL and
per-version checksum embed an explicit version, so they cannot float by simply
dropping a token. Rather than add an unauthenticated GitHub version-resolution
round-trip to every image build, these are **auto-managed**: shellcheck, shfmt,
actionlint, git-cliff, hadolint, opentofu, nfpm, scorecard, trivy, yq, uv (the
package toolchain images only), and cargo-nextest and cargo-deny (the rust
image only). cargo-llvm-cov (the rust image only) is auto-managed the same way,
through its `ARG CARGO_LLVM_COV_VERSION=` pin, though it is built from
crates.io with `cargo install --locked` rather than downloaded.

D2 (`common/d2.dockerfile`, in `base`) is not auto-managed. It is a
**deliberate reproducibility hold**: it is pinned at `0.10.1`, recorded in
`pins.yml` as an `active` pin with a null `inducing_release`, and the daily
refresh never moves it (it is not in the bumper's repo map). Its `reason`
records that the hold is not a break-hold. Rendered diagrams change only when
a human bumps the version in the fragment and in `pins.yml` together.

They stay pinned in source (hermetic, reproducible, revertible) while the daily
`upstream-refresh` job in
[`ops.yml`](https://github.com/vergil-project/vergil-containers/blob/develop/.github/workflows/ops.yml)
tracks the leading edge:

- Runs daily at 01:37 UTC with the rest of `ops.yml` (and on demand). It calls the reusable
  `ops-upstream-refresh.yml` workflow from vergil-actions, which runs
  `vrg-upstream-refresh` with this repo's `[upstream-refresh].hook`,
  `docker/pins/upstream-refresh.sh`. For each tool the hook resolves the newest
  release via the `/releases/latest` redirect
  (`docker/pins/resolve_latest.py`; cargo-nextest through nextest's
  `get.nexte.st/latest/linux` redirect instead, since its repository also
  publishes other crates' releases), rewrites the `ARG *_VERSION=` pins in
  `docker/common/*`, and regenerates `CATALOG.md`. For a prebuilt tool whose
  digests are pinned in source (`TOOL_DIGESTS`: hadolint, opentofu, nfpm,
  scorecard, trivy, uv, yq, actionlint, shellcheck, shfmt, git-cliff,
  cargo-nextest and cargo-deny, each in a fragment of its own), it also reads
  each architecture's sha256 from the release's checksum files (for
  shellcheck and shfmt, which publish none, it downloads each asset and
  hashes it itself, and for git-cliff, which publishes only a SHA-512, it
  checks the downloaded asset against that before hashing it) and rewrites
  the `ARG *_SHA256_AMD64=` and `_ARM64=` lines in the same run. The lookups
  all finish before anything is written, so a missing or malformed checksum
  fails the refresh, naming the tool and the architecture, with no fragment
  changed. So does a digest change with no version change: a published
  release's files never change, and the refresh PR merges itself, so the
  refresh stops, naming the tool and the version, for a human to look into
  the upstream release before moving the digests by hand.
- The hook runs in a job that holds no secrets. A second job checks its patch
  against the **path fence**, the `[upstream-refresh].paths` allowlist in
  [`vergil.toml`](https://github.com/vergil-project/vergil-containers/blob/develop/vergil.toml):
  only the pin lines of `docker/common/*`, `docker/pins/workflow-images.txt`
  and `docker/pins/toolchains.yml` may change, no pinned version may go down,
  and the generated `docker/versions/matrix.json` and `CATALOG.md` may be
  rewritten. Nothing under `.github/` may change. A patch that breaks a rule
  fails the run, naming the file and the rule, and nothing is pushed.
- **Only if something drifted** it opens one bump PR on a new
  `automation/upstream-refresh/<run-id>` branch, titled
  `chore(upstream): refresh upstream inputs` and authored by the org
  automation App (so the PR fires CI and every bump is validated). It closes
  an earlier run's open refresh PR first. **The PR merges itself** once its
  CI passes, with no human merge (epic
  [vergil-project/.github#1168](https://github.com/vergil-project/.github/issues/1168)).
  PR CI is the gate: `quality / evidence`, a required check, needs
  `quality / custom`, which runs `check_pins.py` and `generate.py --check`.
  A run whose PR did not merge, or that failed, is a red scheduled run.

This is how a leading-edge CVE fix reaches the images without a hand edit — for
example the trivy `0.70.0 → 0.72.0` security bump landed through the bumper.

### Tool images in workflows

The refresh rewrites only the data files its path fence allows, and the fence
always refuses any change under `.github/`, so it can never move a version
written into a workflow. A workflow therefore never pins a tool image itself: the CI and
publish Trivy gates read the images' own Trivy from its auto-managed pin
(`docker/pins/workflow_images.py trivy-image`).

A tool image that no image ships has no fragment pin to read, so its version
is a line in `docker/pins/workflow-images.txt`. Today that is PR CI's job-local
`registry` service (`ci-images.yml`), read by
`docker/pins/workflow_images.py registry-image` (issue #914). The refresh moves
each of these pins to the newest release of its upstream repository
(`distribution/distribution` for the registry) **within its major version
only**. A newest release in another major version fails the refresh with an
error naming the tool, so a major move is always made by hand, in a reviewed
PR, after checking the new major's changes against how the workflow uses the
image. Until that PR lands, every refresh fails, so no other bump is
delivered either. A change to the pin file rebuilds every image in PR CI,
which runs the new registry as it builds them.

The gate `docker/pins/workflow_images.py check`, run by
`scripts/bin/validate-custom`, fails on any image a workflow pins by a literal
version or digest unless it is declared, with why it is accepted, in that
script's `UNMANAGED` map (empty today), and on a declaration no workflow uses
any more (issue #855).

## Language toolchain pins

The language images download their toolchain rather than install it from a
package: python-build-standalone for the python family, the go.dev tarballs,
the nodejs.org tarballs (the ts-node family and `base`'s core Node), and Rust
through a pinned `rustup-init`. Each series is pinned in
[`docker/pins/toolchains.yml`](https://github.com/vergil-project/vergil-containers/blob/develop/docker/pins/toolchains.yml)
by its exact release and, for every verified download, the SHA-256 of each
architecture's file (`amd64` and `arm64`). Rust pins its exact `x.y.z` release
with no hash, since rustup checks each component against the release's channel
manifest; `rustup-init` itself is pinned by version and hash. The image build
checks the download against the pin and resolves nothing over the network
itself. Inside the Rust image the pinned release is also the only toolchain
rustup will run: the image sets `RUSTUP_TOOLCHAIN` to it and turns
auto-install off, so a repo's `rust-toolchain.toml` cannot select or download
another toolchain (see [Rust](../images/index.md#rust)).

- **One pin per listed series.** `check_pins.py` fails when a python, go, rust
  or ts-node series in the version manifest, or the core Node major
  (`core.node` in `manifest.yml`), has no pin; when a pin is for a series that
  is neither; and when a python, go, node or `rustup-init` pin lacks either
  architecture's hash. The core Python needs no pin: `base` installs it with
  `uv python install`, and the parent image's pinned uv picks the patch.
- **The matrix carries the pins.** `generate.py` puts each family's pin into its
  `matrix.json` entry's `build-args` (`TOOLCHAIN_VERSION`,
  `TOOLCHAIN_SHA256_AMD64`, `TOOLCHAIN_SHA256_ARM64`, plus `PBS_RELEASE` for
  python and `RUSTUP_INIT_VERSION` with its two hashes for rust), so a moved pin
  is a matrix change, and PR CI rebuilds the images it reaches.
- **The daily refresh moves them.** The same `upstream-refresh.sh` hook runs
  `uv run docker/pins/resolve_toolchains.py --write`, which moves every pin to
  the newest patch of its series with both architectures' hashes, then
  regenerates `matrix.json` and `CATALOG.md`. Any failed lookup exits non-zero,
  so the refresh pushes nothing, and so does an upstream that lists a new hash
  for a release already pinned: a published release's files never change, so
  that is for a human to look into. Run the resolver without `--write` to see what
  it would change.
- **Lifecycle PRs carry their own pin.** An add PR from the lifecycle
  automation resolves the new series' pin with the same resolver the refresh
  uses and writes it to `toolchains.yml`, along with `rustup-init` if a
  Rust add finds it unpinned. A drop PR removes the series' pin, unless the
  manifest still needs it: the `node` pin of the `core.node` major stays
  when the ts-node family drops that major. No other pin changes: an add never
  moves another series to a newer patch, which stays the daily refresh's job.
  Each PR regenerates `CATALOG.md` from its edited pins, so it passes
  `check_pins.py` and `generate_catalog.py --check` as opened. A pin that
  cannot be resolved (the upstream is unreachable or has no release of the
  series) fails that one change in the lifecycle run, and the run reports it.
  The lifecycle check is
  [turned off](../languages/lifecycle.md#the-check-is-turned-off) until
  [vergil-project/.github#1128](https://github.com/vergil-project/.github/issues/1128),
  so for now it opens no such PR: a window change is a manual add or drop, as
  the next point says.
- **Never hand-edit a pin.** Run the resolver instead: it pins exactly the
  series the manifest lists. A manual add or drop edits the manifest, runs the
  resolver and the generators, and commits them together.

## Exposure report — pins due for re-evaluation

`docker/pins/report_exposure.py` (WS4) generates the internal-state
observability view of the pins. No workflow runs it: run it by hand
(`uv run report_exposure.py` in `docker/pins/`) when you want the view. The
daily `upstream-refresh` job is the path that fixes pin lag, and a lag it
cannot fix fails that job. It reports:

- **Due for re-evaluation** (the headline signal): active pins whose
  `inducing_release` is no longer the leading edge — i.e. Tenet 6's trigger has
  fired and the pin must be reconsidered per the lifecycle below.
- The **auto-managed** set and their leading-edge constraints.
- **Installed tool versions per image** (pinned and floating), joined with pin
  state.

It is deliberately scoped to what is local and un-driftable — one upstream
"latest" lookup per pinned tool, no full cross-registry drift tracker. A tool
whose latest cannot be resolved is simply absent from the report (unknowns never
raise a false alarm). Full upstream-distance drift tracking is the report-only
Dependabot follow-on (epic
[vergil-project/.github#158](https://github.com/vergil-project/.github/issues/158)),
intentionally not built here.

## Re-evaluation lifecycle (operator guidance)

When the exposure report flags a pin as due for re-evaluation — the leading edge
has moved past its `inducing_release` — work it through this algorithm (spec
§4.3). Which branch you take depends on whether the pin's problem is
**deterministic** (reproducible and testable) or not.

### Deterministic pin (the problem is reproducible → testable)

1. Test the new leading edge against the known problem.
2. **Problem gone** → **delete the pin** (state → `freed`); the tool floats
   again.
3. **Problem persists** → **re-anchor**: set `inducing_release` to the new
   leading edge and keep holding. The trigger will not fire again until
   something *newer* than the new anchor appears. A persistent problem advances
   the anchor; it does not delete the pin.

### Non-deterministic / stability pin (cannot pre-test)

1. **Suppress and observe**: set state → `under-evaluation` (the constraint is
   no longer enforced, so the tool floats to the new leading edge), add a note,
   and open a **scheduled follow-up issue** to proactively check stability at a
   future date. [Image Rollback (Repoint)](rollback.md) covers the interim if
   instability recurs.
2. **Instability recurs** → restore the pin (state → `active`, re-anchor past
   the bad release).
3. **Stable across the evaluation window** → set state → `freed`.

**Mechanization boundary:** the *trigger* is fully mechanized (the exposure
report flags it) and the deterministic re-test often is (a CI test); the
non-deterministic observation is not — but its *process* is fully described (the
`under-evaluation` state plus a tracking issue), so nothing silently rots.

## See also

- [`docker/pins/CATALOG.md`](https://github.com/vergil-project/vergil-containers/blob/develop/docker/pins/CATALOG.md)
  — the generated source of truth for current versions.
- [Image Rollback (Repoint)](rollback.md) — Axis-B recovery when a bad float
  ships.
- [Package Hygiene](package-hygiene.md) — datestamp-alias retention that keeps
  rollback targets available.
- [Images](../images/index.md) — the tool inventory per image.
