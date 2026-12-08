# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/)
and this project adheres to [Semantic Versioning](https://semver.org/).

## [2.1.55] - 2026-12-08

### Bug fixes

- extend the bundled-npm ignore group to the new findings (#1099) (#1100)
- extend the bundled-npm ignore group to the new finding (#1105) (#1106)

### CI

- suppress the two tar-8-only node-tar findings (#1115) (#1116)

### Chores

- sync the managed files with the released templates (#1092)
- refresh upstream inputs (#1093)
- sync the managed files with the released templates (#1094)
- refresh upstream inputs (#1103)
- refresh upstream inputs (#1110)

### Documentation

- link Languages and Operations from the home page (#1101) (#1102)
- add the Mermaid fence and pinned runtime to the site (#1111)

### Features

- key the pkg- OS-upgrade layer by the publish run's UTC timestamp (#1098)
- add the pinned D2 binary to the base image (#1112)

## [2.1.54] - 2026-12-02

### Bug fixes

- unblock the base image publish gate (#1087)

### Build

- set DEBIAN_FRONTEND and TZ in the base image environment (#1068)

## [2.1.53] - 2026-12-01

### Features

- sign and verify a throwaway rpm in the release tools check (#1079)

## [2.1.52] - 2026-11-30

### Bug fixes

- run the uv tools on Python 3.14 so lxml builds from a wheel (#1069) (#1070)

### Features

- install createrepo-c in base for the package index's dnf metadata (#1074)

## [2.1.51] - 2026-11-28

### Bug fixes

- return package cleanup to the classic PAT (#1050)
- fail a package cleanup leg whose deletes were not done (#1051)
- delete packages with GITHUB_TOKEN in package cleanup (#1055)

### CI

- run the container jobs as the App (#1048)

### Chores

- sync the managed files with the released templates (#1040)
- refresh upstream inputs (#1041)
- sync the managed files with the released templates (#1059)
- sync the managed files with the released templates (#1061)
- refresh upstream inputs (#1062)
- refresh upstream inputs (#1064)

### Documentation

- say GHCR_CLEANUP_TOKEN lives only in the automation environment (#1047)
- narrow the package-cleanup identity-exception reason to deletes and untags (#1058)

### Features

- pin actionlint's per-architecture digests in source (#974)
- pin shellcheck's and shfmt's per-architecture digests in source (#994)
- pin git-cliff's per-architecture digests in source (#995)

### Reverts

- log in to GHCR with GITHUB_TOKEN again for the dev rebuild (#1045)

## [2.1.50] - 2026-11-24

### CI

- record why the package workflows keep a run-level concurrency group (#1010)
- read the automation App secrets from the automation environment (#1023)
- add an App-token dry run to package cleanup (#1031)
- log in to GHCR as the App for the dev rebuild (#1035)

### Chores

- sync the managed files with the released templates (#1022)

### Documentation

- fix the markdownlint errors in the Scorecard snapshots (#1015)
- say the language-lifecycle job is turned off (#1018)
- record that container job failures report to the operations queue (#1028)

### Features

- the daily agent audit (#1027)

### Testing

- allow the App keys by name to this repo's own workflow (#1032)

## [2.1.49] - 2026-11-23

### CI

- deprecate the report-only pin-exposure job (#1001)
- pass the App secrets to the shared docs workflows (#1008)

### Chores

- refresh upstream inputs (#1011)

### Documentation

- drop the public-repo qualifier from the ad-hoc epic comment (#1005)
- point the lifecycle comment at the manifest for the pr families (#1006)

### Features

- remove license-checker from the ts-node images (#1002)
- label every image with the release and commit that built it (#1007)
- report the container jobs to the operations queue (#1009)

## [2.1.48] - 2026-11-23

### Bug fixes

- update a vulnerable base-image Python dependency of semgrep (#992)

### CI

- disable the language lifecycle job until its re-architecture (#984)
- stop granting actions: read to the security job (#985)

### Chores

- refresh upstream inputs (#993)

## [2.1.47] - 2026-11-19

### Bug fixes

- suppress CVE-2026-97054 in Go CLIs and ubuntu:26.04's pebble (#973)

### CI

- pass the automation App secrets to the release (#969)

### Chores

- refresh upstream inputs (#963)

### Documentation

- name the core.node pin exception for drop PRs; TypeScript needs no pin (#962)

### Features

- move the core Python to a managed 3.15 and drop the vergil apt source (#970)

## [2.1.46] - 2026-11-18

### Documentation

- describe the ts-node window under pr automation (#957)

### Features

- move ts-node to pr lifecycle automation (#956)

## [2.1.45] - 2026-11-17

### Bug fixes

- retry a transient upstream fetch failure in the lifecycle check (#948)

### Features

- pin per-architecture digests in source for the remaining auto-managed prebuilt tools (#950)
- add ts-node 26 (#949)
- add rust 1.100 (#935)
- drop rust 1.98 (EOL 2026-10-01) (#936)

## [2.1.44] - 2026-11-17

### Chores

- add the path fence allowlist and drop the human merge gate from the docs (#931)
- refresh upstream inputs (#933)
- mark the pinned digests with the path fence's hash group (#937)
- refresh upstream inputs (#938)

### Documentation

- describe cargo-deny and cargo-llvm-cov as pinned Rust image tools (#930)
- say upstream refresh PRs merge themselves once CI passes (#941)

### Features

- detect new Rust series from the stable channel, not endoflife.date (#940)
- leave repo-declared TypeScript tools to the repo (#942)

## [2.1.43] - 2026-11-16

### Bug fixes

- run reap-aliases after cleanup so the two never race on a package (#911)
- run the images' auto-managed Trivy in the CI and publish gates (#915)
- resolve every pinned tool in the pin-exposure report (#916)

### CI

- move the image build's registry service to 3.x under a managed pin (#919)

### Chores

- sync the managed files with the released templates (#909)

### Documentation

- use the versioned /latest/ path in links to Vergil docs sites (#923)

### Features

- make live deletion the default and retire the dry-run gate (#912)
- pin prebuilt tool digests in source and verify cargo-nextest against them (#920)
- pin cargo-deny and cargo-llvm-cov through refreshed fragments (#922)

## [2.1.42] - 2026-11-15

### Bug fixes

- queue image publishes instead of cancelling the one in flight (#898)
- force IPv4 and retry the apt.llvm.org apt steps in the C++ images (#905)

### Build

- run hadolint in validate-custom so local validation matches CI (#896)

### CI

- fail the nightly when the pin-exposure report itself fails (#902)

### Documentation

- bring the Rust policy page's dated window facts to the 2026-11-15 check (#895)
- add the C++ and TypeScript family sections to the images page (#897)
- describe the nightly config update and scope the no-auto-merge rule (#900)

### Features

- add yq to the base image (#903)

## [2.1.41] - 2026-11-14

### Bug fixes

- decode gzip and deflate response bodies in the upstream fetchers (#888)

### CI

- move the nightly ops cron to the 01:xx UTC hour (#881)

### Chores

- sync the managed files with the released templates (#873)

### Documentation

- describe Rust's versions under pr automation (#887)

### Features

- move Rust to pr lifecycle automation (#874)
- add rust 1.99 (#875)
- add rust 1.98 (#876)
- drop rust 1.93 (EOL 2026-03-06) (#877)
- drop rust 1.92 (EOL 2026-01-22) (#878)
- add cargo-nextest to the rust images (#890)

## [2.1.40] - 2026-11-13

### Bug fixes

- suppress krb5-libs HIGH CVEs blocking the dev-pkg-rhel:9 publish (#867)
- write and remove toolchain pins in lifecycle add and drop PRs (#868)

### CI

- scope the lifecycle App tokens in ops.yml to the permissions each step calls (#857)

### Documentation

- finish the Ubuntu 24.04 documentation sweep in vergil-containers (#852)

### Features

- pin rustup to the image's own toolchain (#864)

### Refactoring

- render the matrix and pin catalog from pins passed in (#863)

## [2.1.39] - 2026-11-12

### Bug fixes

- choose the mirror list from the archive hosts ubuntu.sources names (#846)
- re-run the pkg images' OS upgrade on the first build of each UTC day (#847)

### CI

- pin GitHub-hosted runners to ubuntu-24.04 (#843)

## [2.1.38] - 2026-11-11

### Bug fixes

- wrap semgrep to cap the stack hard limit, and scan at build time (#827)

### Documentation

- reflect epic 213's native per-arch publish and PR image selection (#817)
- describe the pkg-ubuntu and pkg-rhel package toolchain images (#828)
- state the setup action's current marker contract in the marker fragment (#829)
- publish the OS-usage table and update CVE triage (#834)

### Features

- pin the language toolchains by version and hash, refreshed daily (#816)
- build base on pkg-ubuntu 24.04 with vergil-python and a side-by-side Node (#818)
- build python images on base, with a pinned toolchain (#822)
- build go images on base, with a pinned toolchain (#823)
- build rust images on base, with a pinned toolchain (#830)
- build cpp-clang images on base, with a pinned toolchain (#831)
- build cpp-gcc images on base, with a pinned toolchain (#832)
- build ts-node images on base, with a pinned toolchain (#833)
- fallback mirrors outside Canonical's domain for both architectures (#838)

## [2.1.37] - 2026-11-10

### CI

- upload ci-evidence-images and set [ci].images = true (#805)

### Chores

- sync the managed .claude/settings.json (#804)

## [2.1.36] - 2026-11-10

### CI

- build images natively per arch, stitch the multi-arch manifest and fold base into the matrix (#774)
- retry the per-arch push by digest on a sporadic GHCR denial (#796)
- build and scan only the images a PR changes, with one aggregating gate (#795)

### Features

- build images in tiers from their manifest parents, with per-entry build args (#775)
- derive each image's @include dependency graph (#784)
- select the images a change affects from its paths and matrix diff (#791)
- add a toolchains section for non-language images (#793)
- add pkg-ubuntu and pkg-rhel package toolchain images (#797)

### Refactoring

- declare pyyaml in each script and run them with uv run (#792)

## [2.1.35] - 2026-11-09

### Chores

- sync guard.sh with vergil-tooling's managed hook guard shim (#766)

### Refactoring

- remove the Java image, its lifecycle adapter and osv-scanner (#769)

## [2.1.34] - 2026-11-07

### Bug fixes

- restore the image Trivy gate for CVE-2026-78661 (#756)
- retry transient network fetches in image builds and attestation (#759)

### CI

- keep the manifest cache warm with a mid-week restore (#758)

### Chores

- sync the vergil-managed .gitignore block (#741)

### Documentation

- sync the template's build/ exception line (#748)
- retire the standards-and-conventions page (#754)
- point version management at the pinning model and name vrg-container-run (#760)

## [2.1.33] - 2026-10-28

### Bug fixes

- cap fan-out and retry the cleanup action once on ghcr.io 429s (#703)
- fail the build when the NodeSource Node install falls back or mismatches (#704)
- run every quality / pins step in local vrg-validate (#705)
- file lifecycle-check issues under the containers ad-hoc epic (#707)
- separate dev and prod Trivy image scans in code scanning (#710)
- distinguish a Trivy scan error from CRITICAL/HIGH findings in the publish gate (#722)
- run the prod nightly from main's copy of the publish workflow (#733)
- ignore new undici and go-jose CVEs that have no reachable fix (#734)

### CI

- run the tool bumps through vrg-upstream-refresh (#712)
- move the upstream refresh from bump-tools.yml into ops.yml (#714)
- drop the quality / pins job now that the custom stage runs in PR CI (#719)

### Chores

- stop tracking generated changelog/releases docs (#708)
- sync the vergil-managed .gitignore block (#724)

### Documentation

- document the Trivy scanning architecture and the expected PR code-scanning warning (#702)
- fix stale tool versions, command names and package grants (#706)
- correct the nightly rebuild time and scope (#711)
- describe vergil-python's multi-series runtime build (#718)
- steering and settings sweep (epic 558) (#735)

### Features

- ship pinned osv-scanner in the dev-java images (#709)

## [2.1.32] - 2026-10-25

### Bug fixes

- fill in the upstream ga/eol dates for the seeded manifest versions (#674)
- bump the smoke fixture to vitest 5 to clear its npm lockfile advisories (#676)
- ignore CVE-2026-109869 in npm's bundled undici until npm ships a fix (#679)

### Chores

- return the npm install to npm@latest now that latest is 12.2.1 (#680)
- sync the vergil-managed .gitignore block (#691)

### Documentation

- bring the lifecycle docs in line with epic #407's final state (#672)

### Features

- add rpm to every dev image, as the peer of dpkg (#694)

### Refactoring

- remove the #622 merge hold from lifecycle PRs (#670)

## [2.1.31] - 2026-10-23

### Bug fixes

- read the report image matrix from the frozen manifest, not the live one (#663)

### Chores

- add the report-only dependabot.yml (#665)

### Features

- record the published python 3.15 runtime (#666)

## [2.1.30] - 2026-10-22

### Bug fixes

- run the lifecycle tests on a frozen manifest, not the live one (#658)

### Chores

- re-audit .trivyignore against fresh scans of the current image matrix (#634)

### Features

- add the report-only language adapters (#633)
- run the language lifecycle check nightly with issues for gaps and failures (#635)
- open add and drop PRs for Python and Go (#636)
- record the published vergil-python runtime from the apt index (#638)
- add python 3.15 (#650)
- add go 1.27 (#651)

## [2.1.29] - 2026-10-21

### Bug fixes

- verify hadolint against checksums.sha256 (#603)
- install vergil-tooling before the image Trivy scans (#607)
- clear the image publish Trivy gate (ten fixed HIGH CVEs) (#608)
- fix the dev-go 1.26 build and retire the Go 1.25 image (#609)
- clear the image publish Trivy gate (Go stdlib CVE-2026-111943, x/text CVE-2026-56851) (#626)

### Chores

- bump leading-edge binary tools to latest (#445)
- turn off Claude Code co-author attribution (#612)

### Documentation

- note dev-python image ships pytest-xdist for parallel tests (#594)
- add the per-language support policies (#627)

### Features

- generate every version list from one manifest (#623)
- drop Ruby and GCC 13 from the image matrix (#625)
- add the lifecycle check core with the Python and Go adapters (#628)

### Refactoring

- drop the hardcoded matrix inputs from ci.yml (#596)

## [2.1.28] - 2026-08-28

### Chores

- sync .gitignore to the canonical baseline (#582)
- sync the vergil-managed .gitignore block (#584)
- re-add __pycache__/ as a repo-local ignore (#586)

### Features

- add pytest-xdist to the Python dev image (#588) (#589)

## [2.1.27] - 2026-08-23

### Bug fixes

- pin golangci-lint to v2.12.2 on Go 1.25 (#569) (#570)
- keep exactly one bump PR open instead of one per run (#573) (#576)
- give the exposure report an auto-managed drift signal and actually run it (#574) (#577)

### Chores

- suppress x/mod sumdb pair + node-tar DoS blocking every nightly publish (#567) (#568)
- float go-test-coverage on Go 1.26; keep only the Go 1.25 hold (#571) (#572)

## [2.1.26] - 2026-08-15

### Chores

- reconcile .gitignore to baseline + restagger ops.yml cron (#553) (#554)
- suppress CVE-2026-33818 (encoding/asn1 DoS in bundled Go CLIs) (#555) (#556)
- suppress CVE-2026-56853 (net/http unencrypted HTTP/2 in bundled Go CLIs) (#557) (#558)
- suppress remaining Go 1.26.6/1.25.13 stdlib CVEs (release batch) (#559) (#560)
- audit .trivyignore — remove 137 stale entries, keep 53 (#561) (#562)

## [2.1.25] - 2026-08-13

### Bug fixes

- build nightly prod images from main, not develop (#544)
- triage CVE-2026-46600 (x/net in bundled Go CLIs) to unblock CD publish (#549)

### Documentation

- add ts-node images to the Available Images catalog (#543)
- capture OpenSSF Scorecard as dated snapshot doc (#546)
- document the cd-release CI-evidence harvest and enforcing gate (#547)

## [2.1.24] - 2026-08-11

### Features

- publish ts-node images in the CD matrix (#538)

## [2.1.23] - 2026-08-11

### Bug fixes

- pin container TypeScript to the stable 5.x line (#533)

### Features

- node-22 dev/prod images on shared TS base (#532)

## [2.1.22] - 2026-08-11

### Bug fixes

- triage CVE-2026-71556 (go-git in nfpm) to unblock CD publish (#527)

## [2.1.21] - 2026-08-11

### Features

- node dev/prod image + shared TS base (#522)

## [2.1.20] - 2026-08-05

### Bug fixes

- remove unused osv-scanner from C++ images (#504)

## [2.1.19] - 2026-08-05

### Refactoring

- centralize pip vendored-SBOM skip in trivy.yaml, drop per-image rm (#499)

## [2.1.18] - 2026-08-05

### Bug fixes

- suppress oras-go CVE-2026-50163 (no reachable trivy fix) (#493)

## [2.1.17] - 2026-08-05

### Bug fixes

- close C++ image gaps found by T11 (Conan profile, run-clang-tidy, llvm-cov gcov, osv-scanner) (#488)

## [2.1.16] - 2026-08-04

### Bug fixes

- stop Trivy flagging pip-vendored CVEs via pip's bundled SBOM (#483)

### CI

- publish C++ images to GHCR (#482)

## [2.1.15] - 2026-08-04

### Bug fixes

- clear v2.1.14 docker-publish Trivy gate (setuptools + 3 suppressions) (#476)

### Features

- gcc dev/prod images on shared C++ base (#475)

## [2.1.14] - 2026-08-04

### Features

- clang dev/prod images + shared C++ base (#470)

## [2.1.13] - 2026-07-29

### Bug fixes

- clear docker-publish Trivy gate (npm upgrade + residual CVE suppressions) (#462)

## [2.1.12] - 2026-07-28

### Bug fixes

- drop secrets: inherit from cd.yml (no publish, needs no secrets) (#448)
- package-cleanup startup_failure — newline inside ${{ }} (#449) (#450)
- allow dataaxiom/ghcr-cleanup-action via [actions] override (#452)
- drop reap-aliases exclude-tags rejected by the ReDoS guard (#454)

### Documentation

- reflect epic #155 pinning model across containers docs (#414) (#444)

### Features

- auto-manage 9 binary tools via weekly leading-edge bumper (#443)
- add pandoc to base + language images (#457)

## [2.1.11] - 2026-07-17

### Bug fixes

- bump trivy to 0.72.0 and triage 7 HIGH CVEs blocking docker-publish (#439)

## [2.1.10] - 2026-07-16

### Documentation

- document image repoint rollback procedure (#427)

### Features

- add pin data model, extractor, and CI justification gate (#423)
- publish immutable datestamp image aliases alongside rolling tags (#424)
- generate the pin catalog from Dockerfiles + pins.yml (#425)
- reap datestamp image aliases on a sliding window (prod 30d / dev 7d) (#426)
- audit pins; free loud-failure tools, justify survivors (#428)
- add pin exposure report: due-for-re-evaluation + installed versions per image (#430)
- free govulncheck; document trivy/scorecard as mechanism pins (#422) (#431)
- add nfpm to all language images (#432)

## [2.1.9] - 2026-07-15

### Bug fixes

- grant actions:read so CD starts with cd-release@v2.1 (#406)
- grant actions:read on the release job so CD starts (#409)

### CI

- add on: issues.closed caller for event-driven epic rollup (#401)

### Chores

- relicense to MIT (#403)

### Features

- add nfpm to base dev image for .deb/.rpm packaging (#407)

## [2.1.8] - 2026-07-01

### Bug fixes

- gate Trivy on actionable CVEs only via trivy.yaml (#395) (#396)

## [2.1.7] - 2026-06-30

### Bug fixes

- arm package-cleanup deletion correctly per trigger (#388) (#390)

## [2.1.6] - 2026-06-30

### Chores

- point plugin marketplace at main (single released channel, #45) (#383)
- add GHCR package hygiene tooling (#384) (#385)

## [2.1.5] - 2026-06-27

### Chores

- triage 2026-06-27 kernel CVE wave (#376) (#377)

## [2.1.4] - 2026-06-27

### CI

- add build-only docs verification job to ci.yml (#369)
- honor native no-cache and unconditionally repopulate buildx cache (#370)

### Chores

- gitignore .vergil/ tooling session directory (#367)
- triage 2026-06-26 nightly publish failures (#371) (#372)

### Documentation

- update live references to vergil-containers (#328) (#368)

## [2.1.3] - 2026-06-24

### Bug fixes

- triage 4 new CVEs blocking the 2.1.2 prod publish (#362)

## [2.1.2] - 2026-06-24

### Bug fixes

- triage 42 new CVEs blocking the 2.1.1 prod publish (#351)

### Features

- add OpenTofu to the dev-base image (#353)

## [2.1.1] - 2026-06-23

### Bug fixes

- grant actions: read to the security job (#340)
- pin pip>=26.1.2 to close CVE-2026-8643 (#345)
- pin marketplace source ref to v2.1 (#347)

### Chores

- remove gh CVE-2026-48501 ignore and triage CVE-2026-46244
- triage CVE-2026-42504 to unblock patched-Go image rebuilds

### Features

- add ansible-lint to the common tooling layer (#343)

## [2.1.0] - 2026-06-04

### CI

- add no-cache input to cd-docker-publish (#304)
- conditional cache in build-scan-push job (#304)
- conditional cache in publish-base job (#304)
- nightly no-cache rebuilds for dev and prod (#304)

### Chores

- triage new base-layer CVEs from 2026-06-02 nightly
- triage second wave of base-layer CVEs (kernel batch + gh CLI)
- migrate to vergil v2.1

### Documentation

- add design spec for no-cache nightly rebuild (#304)
- add permissions note to nightly rebuild design (#304)
- add implementation plan for no-cache nightly rebuild (#304)
- design for OSS container runtime in local build.sh (#322)
- move OSS runtime design to docs/specs (#322)
- incorporate pushback fixes into OSS runtime design (#322)
- implementation plan for OSS runtime in build.sh (#322)
- align plan with spec: buildkit failure test + vergil-vm handoff task (#322)
- describe OSS runtime preference for local builds (#322)
- link vergil-vm buildkitd tracking issue (#322)

### Features

- prefer nerdctl over docker in build.sh, docker fallback (#322)

## [2.0.18] - 2026-05-28

### Bug fixes

- suppress CVE-2026-45932 linux-libc-dev kernel BPF CVE blocking docker-publish

## [2.0.17] - 2026-05-28

### Bug fixes

- install vergil-tooling in bare-runner build jobs
- upgrade pip in python-support fragment to fix CVE-2026-8643
- audit trivyignore: remove 182 stale entries and update comments
- remove redundant vergil-tooling install steps from bare-runner build jobs
- replace language: base with container-suffix: base
- remove pip from non-Python images, install uv via standalone installer

### Chores

- bump version to 2.0.13

## [2.0.12] - 2026-05-28

### Bug fixes

- pass app secrets to github-config audit
- suppress DL3003 for checksum verification subshells
- suppress linux-libc-dev CVE-2024-2193 and CVE-2026-43503
- suppress Perl Archive::Tar and Go stdlib CVEs blocking dev image publish
- suppress additional Perl and Go stdlib CVEs from updated Trivy DB
- switch CI container refs from prod-base to dev-base and bump to 2.0.12
- suppress 5 new CVEs blocking dev image publish

### Chores

- bump version to 2.0.8
- add Version label to site header version selector
- suppress five new HIGH CVEs blocking docker-publish
- replace .githooks with Claude Code hook guard
- add missing container parameters and fix stale standards doc
- remove orphaned [workflows.post-merge] from vergil.toml
- align CLAUDE.md with consumer template and drop unsupported primary-language
- revert emergency workarounds after vergil-actions v2.0 rollback
- retrigger CI

### Documentation

- document download integrity verification in architecture page

### Features

- integrate repo docs into site and add Trivy triage runbook
- add checksum verification to binary tool downloads
- add trivy 0.70.0 to security-tools fragment

## [2.0.7] - 2026-05-18

### Bug fixes

- suppress 11 new CVEs blocking CD publish pipeline

### Chores

- bump version to 2.0.7
- remove co-authors section, normalize vergil dep to v2.0

### Documentation

- add scorecard CLI implementation plan for #234
- add scorecard to Common Layer inventory

### Features

- deploy deny rules to project-level settings
- add security-tools fragment with scorecard 5.5.0
- include security-tools in dev-base template

## [2.0.6] - 2026-05-14

### Bug fixes

- suppress CVE-2026-5773 curl SMB connection reuse

### Chores

- add GPL-3 LICENSE file
- bump version to 2.0.6
- remove per-repo templates in favor of org defaults

### Features

- deploy permission model configuration

## [2.0.5] - 2026-05-14

### Chores

- bump version to 2.0.5
- remove stale standard-tooling references and redundant dependency key

## [2.0.4] - 2026-05-13

### Chores

- bump version to 2.0.4

### Documentation

- replace stale standard-tooling references with vergil-docker

## [2.0.3] - 2026-05-13

### Chores

- bump version to 2.0.3

### Documentation

- replace stale standard-tooling-docker references with vergil-docker

## [2.0.1] - 2026-05-13

### Bug fixes

- pin go-test-coverage to v2.18.3 for hadolint DL3062
- suppress new Go stdlib CVEs in Trivy ignore list
- pin go-test-coverage v2.18.3 for Go 1.25 compatibility
- correct trivy action path in cd-docker-publish
- point vergil dependency at v2.0.1 (setup action reads this key)

### CI

- update vergil-actions refs from v1.5 to v2.0

### Chores

- prepare release 1.0.0
- merge main into release/1.0.0
- prepare release 1.0.0
- bump version to 1.5.1
- switch hadolint container references from dev-base to prod-base
- update plugin identity to vergil-marketplace
- add vergil-tooling key to dependencies for config parser compat
- pin vergil-tooling to v2.0.1 for import fix

### Features

- rename to vergil-docker under vergil-project org (#193)

### Refactoring

- align PR and issue templates with standard-tooling

## [1.5.0] - 2026-05-10

### Bug fixes

- scope standalone markdownlint step to README.md only (#197) (#13)
- update trivyignore for new CVEs and pin go-test-coverage (#21)
- add CVE-2026-29786 (tar) to trivyignore (#30)
- add CVE-2025-15558 (gh docker/cli, Windows-only) to trivyignore (#40)
- scan locally-built image with Trivy, not published :latest (#56)
- bump pip to >=26.1 (CVE-2026-3219) (#63)
- triage HIGH/CRITICAL CVEs blocking docker-publish (#68)
- pin standard-tooling-pip fragment to v1.3 (#73)
- bump stale standard-actions trivy pins from @v1.1 to @v1.3 (#80)
- triage jq CVEs blocking docker-publish (post-#78) (#82)
- fix semgrep build and triage new Trivy CVEs (#110)
- add /github/home/.local/bin to PATH for GitHub Actions compatibility (#116)
- triage 8 new linux-libc-dev kernel CVEs blocking docker-publish (#118)
- triage linux-libc-dev kernel CVE blocking docker-publish (#129)
- remove candidate tag cleanup that deletes promoted images (#134)
- triage CVE-2026-33846 and fix trailing blank lines in workflow (#135)
- install uv in non-Python dev images (#136)
- add /workspace/.venv/bin to PATH for uv sync entry points (#142)
- revert /workspace/.venv/bin PATH addition from #141 (#144)
- suppress CVE-2026-42246 (net-imap) in Trivy ignore list (#150)
- suppress new linux-libc-dev kernel CVEs in Trivy ignore list (#151)
- suppress new gnutls, libssh2, and linux-libc-dev CVEs in Trivy ignore list (#158)
- use dev-base container for hadolint instead of downloading binary (#162)
- pass boolean to ci-security reusable workflow inputs (#163)
- ensure both Trivy scans run before gating on vulnerabilities (#166)
- suppress new linux-libc-dev kernel CVEs in Trivy ignore list (#171)
- suppress new linux-libc-dev kernel CVEs in Trivy ignore list (#177)
- suppress CVE-2026-43500 linux-libc-dev kernel CVE in Trivy ignore list (#178)

### CI

- publish dev-docs container to GHCR (#27)
- bump docker/login-action to v4 and attest-build-provenance to v4 for Node.js 24 (#114)
- bump Docker actions to Node.js 24-compatible versions (#133)
- adopt standard-actions v1.5 reusable workflows and bump to 1.5.0 (#146)
- remove redundant bespoke shellcheck job (#148)

### Chores

- suppress four new CVEs in trivyignore
- use .markdownlintignore for lint exclusions (#190) (#9)
- install standard-tooling plugin via marketplace (#12)
- ban MEMORY.md usage in CLAUDE.md (#35)
- add trivy-out.json to .gitignore (#36)
- vendor .githooks gate + .yamllint; clean stale CLAUDE.md refs (#53) (#54)
- migrate standard-actions refs from @develop to @v1.3 (#70)
- remove add-to-project.yml workflow (#76)
- upgrade standard-actions from @v1.3 to @v1.4 (#83)
- bump ST_TOOLING_TAG from v1.3 to v1.4 (#85)
- bootstrap st-config.toml for cache-first docker workflow (#93)
- strip pre-baked standard-tooling from all dev container images (#94) (#95)
- seed standard-tooling.toml (#98)
- strip config sections from repository-standards.md (#100)
- remove legacy st-config.toml (#102)
- add [workflows.post-merge] section listing docker-publish (#120)
- add memory management policy (#122)
- remove standalone markdownlint CI job (standard-tooling#476) (#124)
- update st-validate-local reference to st-validate (#159)
- fleet-wide config and workflow cleanup (#160)
- shorten issue template header comments to fit yamllint line-length (#164)
- migrate to reusable publish/docs workflows (#167)
- add [ci] section to standard-tooling.toml (#174)

### Documentation

- add MkDocs/mike documentation site (#4)
- document GHCR package access prerequisites for publishing (#6)
- add GHCR publishing prerequisites to MkDocs site (#8)
- update documentation for templating system and current tooling inventory (#43)
- add cliff config + regenerate CHANGELOG; sanity-check docs accuracy (#58)
- remove include directives and downgrade standards-and-conventions refs (#87)
- add versioned image tags spec and pushback review (#88)
- comprehensive documentation review for consistency (#90)
- add implementation plan and review docs for host-only tool guardrails (#96)
- add multi-arch design spec, implementation plan, and review reports (#126)
- fix hadolint arch labels and add revised alignment review (#130)
- update documentation to reflect current image contents and multi-arch publishing (#138)
- replace stale repository-standards.md references with standard-tooling.toml (#168)
- review and update repository documentation (#169)

### Features

- initial repository with Docker dev container images
- add cross-language validation tools to all dev containers (#15)
- add go-test-coverage to Go dev image (#17)
- update cargo-deny to 0.19.0 for CVSS 4.0 support (#24)
- add dev-docs image for containerised MkDocs preview (#26)
- install standard-tooling in all dev container images (#29)
- add Node.js and markdownlint-cli to dev-docs image (#32)
- install gh CLI in all dev container images (#33)
- modernize tool installation and remove taplo from dev containers (#38)
- replace Dockerfiles with templated fragments and add git-cliff (#41)
- add openssh-client to all container images (#46)
- adopt git worktree convention for parallel AI agent development (#49)
- pin standard-tooling to rolling minor tag; rebuild on release (#51) (#52)
- prune dangling images and stale build cache after local build (#74)
- add jq to all dev container images (#78)
- add ~/.local/bin to default PATH in all dev container images (#103) (#104)
- bake pyyaml, semgrep, and hadolint into dev container images (#109)
- publish multi-arch (amd64 + arm64) dev container images (#131)
- add license_finder to dev-ruby image (#156)
- adopt CI/CD workflow convention (#383) (#172)
- add reusable docker-publish workflow with dev/prod naming and nightly rebuilds (#175)

### Refactoring

- rename dev-docs to dev-base with full common tooling (#44)

### Styling

- fix table alignment and code fence language for markdownlint (#5)
