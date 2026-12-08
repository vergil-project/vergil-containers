# /// script
# dependencies = ["packaging", "pyyaml"]
# ///
"""WS4 exposure report: what is pinned, in what state, and which pins are due
for re-evaluation (leading edge has moved past the inducing_release).

Internal-state observability only. The upstream-latest lookup is intentionally
minimal and best-effort — full upstream-distance drift tracking is the
Dependabot follow-on (epic vergil-project/.github#158), deliberately NOT built
here. A tool whose latest version cannot be resolved is simply absent from
`latest`, which means it is not flagged (unknowns never raise a false alarm)."""
from __future__ import annotations

import sys
from pathlib import Path

from packaging.version import InvalidVersion, Version

import check_pins
import extract_pins
import harvest_installed
import resolve_latest

# The image matrix comes from the version manifest in the sibling
# docker/versions/ directory (epic vergil-project/.github#407).
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "versions"))
import manifest  # noqa: E402


def source_pins(root: Path) -> dict[str, str]:
    """Version-of-record per tool, read from the templates. For auto-managed
    tools the source pin IS the current version (pins.yml carries only a
    descriptive constraint), so this is what must be compared against upstream.
    Where a tool is pinned per-image (a `case` on the runtime version, e.g.
    go-test-coverage), the NEWEST pin wins — the older one is a deliberate
    per-image hold, not drift."""
    newest: dict[str, str] = {}
    for pin in extract_pins.extract(root):
        try:
            candidate = Version(pin.version)
        except InvalidVersion:
            continue
        current = newest.get(pin.tool)
        if current is None or candidate > Version(current):
            newest[pin.tool] = pin.version
    return newest


def auto_managed_behind(
    pins: dict, pinned: dict[str, str], latest: dict[str, str]
) -> list[tuple[str, str, str]]:
    """Auto-managed tools whose source pin trails the newest upstream release.

    This is a SEPARATE signal from `due_for_reevaluation`, deliberately. That
    list means "a break-hold whose inducing_release is no longer leading edge,
    so the reason for the hold must be reconsidered" — a question that does not
    apply to auto-managed tools, which carry no inducing_release and are
    *supposed* to move. Folding the two together would conflate "this pin's
    justification may have expired" with "this pin is merely behind".

    Behind means the daily bumper's PR has not merged (it merges itself once CI
    passes, epic vergil-project/.github#1168, so the run failed or its PR did not
    merge), so nothing has carried the new version into the images. Unresolvable or unparseable versions are skipped:
    unknowns never raise a false alarm. Returns (tool, pinned, latest)."""
    out = []
    for tool, meta in pins.items():
        if meta.get("state") != "auto-managed":
            continue
        have, newest = pinned.get(tool), latest.get(tool)
        if not have or not newest:
            continue
        try:
            if Version(newest) > Version(have):
                out.append((tool, have, newest))
        except InvalidVersion:
            continue
    return sorted(out)


def due_for_reevaluation(pins: dict, latest: dict[str, str]) -> list[str]:
    """Active pins whose inducing_release is strictly older than the latest
    known upstream release. Pins that are not active, that carry no
    inducing_release, or whose latest is unknown are never flagged."""
    out = []
    for tool, meta in pins.items():
        if meta.get("state") != "active" or tool in _NO_UPSTREAM:
            continue
        induced = meta.get("inducing_release")
        newest = latest.get(tool)
        if induced and newest and Version(newest) > Version(induced):
            out.append(tool)
    return sorted(out)


def render(root: Path, latest: dict[str, str], installed: dict[str, dict[str, str]]) -> str:
    """Markdown report: (1) due-for-re-evaluation headline, (2) installed tool
    versions per image (pinned AND floating), (3) the full pin table, with a
    pointer to the pin-lifecycle procedure (spec §4.3)."""
    pins = check_pins.load_pins(root)
    due = due_for_reevaluation(pins, latest)
    pinned = source_pins(root)
    behind = auto_managed_behind(pins, pinned, latest)
    lines = [
        "# Pin exposure report\n",
        "> Re-evaluation procedure: see the pin lifecycle (spec §4.3), published "
        "in the site docs under epic #155's docs-review gate (#414).\n",
        "## Due for re-evaluation\n",
    ]
    lines += [
        f"- **{t}** — inducing release {pins[t]['inducing_release']} is no "
        f"longer leading edge ({latest.get(t)}); re-evaluate per lifecycle."
        for t in due
    ] or ["- none\n"]
    lines.append("\n## Auto-managed tools behind the leading edge\n")
    lines.append(
        "> These float via the daily `upstream-refresh` job in `ops.yml` (#435), whose "
        "PR merges itself once CI passes (epic vergil-project/.github#1168). Anything "
        "listed here means the bump has not landed: check the job's latest run, and any "
        "open PR on an `automation/upstream-refresh/` branch.\n"
    )
    lines += [
        f"- **{t}** — pinned {have}, upstream {newest}; the bump has not landed."
        for t, have, newest in behind
    ] or ["- none — every auto-managed tool is at its leading edge.\n"]
    auto = sorted(t for t, m in pins.items() if m.get("state") == "auto-managed")
    lines.append("\n## Auto-managed (leading edge, daily bumper)\n")
    lines.append(
        "> Floated to the newest upstream release by the `upstream-refresh` job in `ops.yml` "
        "(#435); the pin stays in source for reproducibility.\n"
    )
    lines += [
        f"- {t}: {pins[t]['constraint']}"
        f" [pinned {pinned.get(t, '?')}, upstream {latest.get(t, 'unknown')}]"
        for t in auto
    ] or ["- none\n"]
    lines.append("\n## Installed tool versions per image\n")
    for image in sorted(installed):
        lines.append(f"### {image}")
        for tool, ver in sorted(installed[image].items()):
            state = pins.get(tool, {}).get("state", "floating")
            lines.append(f"- {tool}: {ver} [{state}]")
    lines.append("\n## All pins\n")
    for t, m in sorted(pins.items()):
        lines.append(f"- {t} [{m['state']}] {m['constraint']} — {m['reason']}")
    return "\n".join(lines) + "\n"


# --- CLI-only best-effort upstream-latest + image harvest -------------------
# Everything below runs only under __main__; the unit tests inject `latest`,
# `fetch` and `probe`, so no network or Docker call is ever made during testing.

# Pinned tool → the GitHub repo its latest release is resolved from. Built from
# the bumper's map (resolve_latest.TOOL_REPOS), so a tool added to the
# auto-managed pins is covered here with no second edit: yq and cargo-nextest
# had dropped out of the hand-kept copy this replaced (vergil-containers#901).
# Only a pinned tool the bumper does not float (an `active` break-hold) is
# listed in _REPORT_ONLY_REPOS. test_report.py fails when a pins.yml tool has
# no entry, or when a report-only entry is not a pinned tool the bumper lacks.
# Unpinned tools (npm/PyPI/Go-module distribution) are not resolved here: that
# is the drift-tracker's job, not this internal-state report.
_REPORT_ONLY_REPOS = {
    "go-test-coverage": "vladopajic/go-test-coverage",
    # d2 is a deliberate hold (epic vergil-project/.github#2053), never floated
    # by the bumper, so it is report-only here; its latest is shown, not acted on.
    "d2": "d2lang/d2",
}
_GITHUB_REPOS = {**resolve_latest.TOOL_REPOS, **_REPORT_ONLY_REPOS}

# Pinned entries that are not a release of one upstream project, so there is no
# latest release to compare: tool -> why. They are never resolved, never warned
# about, and never flagged due for re-evaluation (their inducing_release is a
# description, not a version). test_report.py requires every pinned tool to be
# in exactly one of _GITHUB_REPOS or this map.
_NO_UPSTREAM = {
    "uv-tools-python": "freed when lxml and the other C-extension dependencies "
    "of the uv tools publish cp315 wheels, not by one upstream's release",
}


def _matrix(root: Path) -> dict[str, list[str]]:
    """Image matrix read from docker/versions/manifest.yml (`root` is docker/).

    Base carries no runtime and is not a manifest family, so it is added here.
    The toolchain images (the manifest's `toolchains:`, vergil-containers#728)
    are published like the families, so they follow them, every key at every
    version. A manifest that cannot be loaded raises ManifestError: never a
    stale list."""
    m = manifest.load_manifest(root / "versions" / "manifest.yml")
    matrix = {"base": ["latest"]}
    for family in m.families:
        matrix[family.key] = [v.version for v in family.versions]
    for toolchain in m.toolchains:
        matrix[toolchain.key] = list(toolchain.versions)
    return matrix


def _latest_from_github(tool: str, repo: str, fetch=resolve_latest._curl_location) -> str | None:
    """Best-effort latest x.y.z for `tool`, resolved as the bumper resolves it
    (resolve_latest.resolve_tool): from its documented latest-binary URL where
    it has one (cargo-nextest), else `repo`'s latest release, with its tag
    prefix.

    Uses the same `/releases/latest` **redirect** as `resolve_latest.py` rather
    than `api.github.com`: #435 rejected the API here because its unauthenticated
    limit is 60/hr and is easily exhausted, while the redirect is unmetered. That
    mattered less while this report was only ever run by hand; it matters now
    that it runs on a schedule (#574).

    Best-effort by design, unlike the bumper: the resolver raises
    ResolutionError, and this report downgrades that to a warning (never a silent
    swallow) and returns None, so an unresolvable tool is reported as unknown
    rather than flagged. The bumper must fail loud because it rewrites pins; a
    read-only observability view must not fail a build over one bad lookup."""
    try:
        return resolve_latest.resolve_tool(tool, repo, fetch=fetch)
    except resolve_latest.ResolutionError as exc:
        print(f"::warning::could not resolve latest for {tool} ({repo}): {exc}", file=sys.stderr)
        return None


def _build_latest(tools, fetch=resolve_latest._curl_location) -> dict[str, str]:
    """Latest x.y.z per tool in `tools` (the pinned tools). A tool in
    _NO_UPSTREAM is skipped silently. A tool with no
    _GITHUB_REPOS entry, or whose lookup fails, is warned about and left out,
    so the report shows it as unknown."""
    latest: dict[str, str] = {}
    for tool in tools:
        if tool in _NO_UPSTREAM:
            continue
        repo = _GITHUB_REPOS.get(tool)
        if not repo:
            print(f"::warning::no upstream repo known for pinned tool {tool}", file=sys.stderr)
            continue
        newest = _latest_from_github(tool, repo, fetch=fetch)
        if newest:
            latest[tool] = newest
    return latest


def _image_matrix(prefix: str, root: Path) -> list[str]:
    images = []
    for lang, versions in _matrix(root).items():
        for version in versions:
            images.append(f"{prefix}-{lang}:{version}")
    return images


def main(argv: list[str]) -> int:
    root = Path(__file__).resolve().parent.parent
    # --no-probe skips the per-image Docker harvest. The drift signals need only
    # pins.yml + the templates + one upstream lookup per tool, so the report
    # stays useful anywhere without a Docker socket — including inside a
    # prod-base container (vrg-container-run), where probing every tool in
    # every image would otherwise emit hundreds of ::warning:: lines and harvest
    # nothing. Opting out explicitly beats a silent partial result.
    args = [a for a in argv if a != "--no-probe"]
    probe_images = "--no-probe" not in argv
    prefix = args[0] if args else "prod"
    pins = check_pins.load_pins(root)
    latest = _build_latest(sorted(pins))
    installed = (
        harvest_installed.harvest(_image_matrix(prefix, root), sorted(pins))
        if probe_images
        else {}
    )
    print(render(root, latest=latest, installed=installed))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
