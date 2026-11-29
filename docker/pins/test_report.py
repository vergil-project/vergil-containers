import sys
from pathlib import Path

import yaml

import check_pins
import harvest_installed
import report_exposure as r
import resolve_latest

DOCKER = Path(__file__).resolve().parent.parent

# The image-matrix tests name specific images (prod-python:3.14,
# prod-cpp-gcc:14, ...). They read the frozen test manifest from
# vergil-containers#654, not the live docker/versions/manifest.yml, so a
# lifecycle PR that adds or drops a real version cannot break them (#656).
sys.path.insert(0, str(DOCKER / "versions"))
import frozen  # noqa: E402


def _frozen_image_matrix() -> list[str]:
    """The prod image matrix of the frozen repo tree (built once per run)."""
    return r._image_matrix("prod", frozen.root() / "docker")


def test_flags_pin_when_leading_edge_moved_past_inducer():
    pins = {"foo": {"inducing_release": "2.0.0", "state": "active", "constraint": "<2.0.0", "reason": "x", "deterministic": True}}
    due = r.due_for_reevaluation(pins, latest={"foo": "2.1.0"})
    assert "foo" in due


def test_not_flagged_when_inducer_still_leading():
    pins = {"foo": {"inducing_release": "2.0.0", "state": "active", "constraint": "<2.0.0", "reason": "x", "deterministic": True}}
    assert r.due_for_reevaluation(pins, latest={"foo": "2.0.0"}) == []


def test_harvest_joins_into_report():
    installed = {"prod-go:1.26": {"golangci-lint": "2.12.2", "goimports": "0.45.0"}}
    md = r.render(DOCKER, latest={}, installed=installed)
    assert "prod-go:1.26" in md and "golangci-lint: 2.12.2" in md


def test_auto_managed_surfaced_as_own_category():
    # #435: the report must distinguish auto-managed tools in a dedicated section,
    # separate from the active-pin re-evaluation list. Uses the real pins.yml,
    # where the binary tools (the #418/#422 set) are auto-managed.
    md = r.render(DOCKER, latest={}, installed={})
    assert "## Auto-managed" in md
    section = md.split("## Auto-managed", 1)[1]
    for tool in ("shellcheck", "shfmt", "actionlint", "git-cliff", "hadolint",
                 "opentofu", "nfpm", "trivy", "scorecard", "uv", "cargo-nextest", "yq",
                 "cargo-deny", "cargo-llvm-cov"):
        assert f"- {tool}:" in section


# --- #901: every pinned tool's upstream is known to the report --------------
# yq and cargo-nextest were added to the pins but not to the report's own repo
# map, so the report showed their upstream as unknown. The map is now built from
# the bumper's, and these tests fail when a pinned tool has no entry.

def test_every_pinned_tool_has_an_upstream_repo():
    missing = sorted(set(check_pins.load_pins(DOCKER)) - set(r._GITHUB_REPOS) - set(r._NO_UPSTREAM))
    assert missing == []


def test_no_upstream_tools_are_pinned_and_not_also_mapped_to_a_repo():
    # Exactly one of the two: a no-upstream entry for an unpinned tool is dead,
    # and one that also has a repo would be resolved and compared by release.
    assert set(r._NO_UPSTREAM) <= set(check_pins.load_pins(DOCKER))
    assert not set(r._NO_UPSTREAM) & set(r._GITHUB_REPOS)
    assert all(r._NO_UPSTREAM.values())


def test_no_upstream_pin_is_skipped_silently_and_never_due(capsys):
    assert r._build_latest(["uv-tools-python"], fetch=lambda source: 1 / 0) == {}
    assert capsys.readouterr().err == ""
    pins = {"uv-tools-python": {"state": "active", "constraint": "3.14",
                                "inducing_release": "lxml 6.2.1 / Python 3.15 core (#970)",
                                "reason": "x", "deterministic": True}}
    assert r.due_for_reevaluation(pins, latest={"uv-tools-python": "9.9.9"}) == []


def test_repo_map_carries_the_bumpers_map():
    for tool, repo in resolve_latest.TOOL_REPOS.items():
        assert r._GITHUB_REPOS[tool] == repo


def test_report_only_repos_are_pinned_tools_the_bumper_lacks():
    # A report-only entry for a tool the bumper already knows would shadow its
    # repo; one for an unpinned tool is dead and would hide a stale map.
    pinned = set(check_pins.load_pins(DOCKER))
    for tool in r._REPORT_ONLY_REPOS:
        assert tool in pinned
        assert tool not in resolve_latest.TOOL_REPOS


def test_build_latest_resolves_every_pinned_tool_as_the_bumper_does():
    # Each lookup goes where resolve_latest sends it: cargo-nextest to
    # get.nexte.st, with its cargo-nextest- tag prefix; every other tool to its
    # repo's /releases/latest.
    def location(tool, repo):
        prefix = resolve_latest.TOOL_TAG_PREFIXES.get(tool, "v")
        return f"https://github.com/{repo}/releases/tag/{prefix}9.9.9"

    sources = {resolve_latest.TOOL_LATEST_URLS.get(tool, repo): location(tool, repo)
               for tool, repo in r._GITHUB_REPOS.items()}
    assert sources.keys() >= {"https://get.nexte.st/latest/linux", "mikefarah/yq"}
    pinned = sorted(check_pins.load_pins(DOCKER))
    got = r._build_latest(pinned, fetch=lambda source: sources[source])
    assert got == {tool: "9.9.9" for tool in pinned if tool not in r._NO_UPSTREAM}


def test_exposure_report_resolves_rust_tools():
    # vergil-containers#916 dropped cargo-deny and cargo-llvm-cov from the
    # report; registering them with the bumper (epic vergil-project/.github
    # #1165) brings them back, each resolved from its own repo and tag form.
    assert r._GITHUB_REPOS["cargo-deny"] == "EmbarkStudios/cargo-deny"
    assert r._GITHUB_REPOS["cargo-llvm-cov"] == "taiki-e/cargo-llvm-cov"
    sources = {
        "EmbarkStudios/cargo-deny": "https://github.com/EmbarkStudios/cargo-deny/releases/tag/0.21.1",
        "taiki-e/cargo-llvm-cov": "https://github.com/taiki-e/cargo-llvm-cov/releases/tag/v0.9.2",
    }
    got = r._build_latest(["cargo-deny", "cargo-llvm-cov"], fetch=lambda source: sources[source])
    assert got == {"cargo-deny": "0.21.1", "cargo-llvm-cov": "0.9.2"}


def test_build_latest_warns_and_leaves_out_an_unresolvable_tool(capsys):
    def fetch(source):
        raise resolve_latest.ResolutionError(f"{source}: boom")

    assert r._build_latest(["yq"], fetch=fetch) == {}
    assert "::warning::could not resolve latest for yq (mikefarah/yq)" in capsys.readouterr().err


def test_build_latest_warns_on_a_tool_with_no_repo(capsys):
    assert r._build_latest(["not-a-tool"], fetch=lambda source: "") == {}
    assert "::warning::no upstream repo known for pinned tool not-a-tool" in capsys.readouterr().err


def test_auto_managed_not_flagged_for_reevaluation():
    # auto-managed pins carry no inducing_release and are not `active`, so they
    # never appear in the due-for-re-evaluation list even when upstream moves.
    pins = {"foo": {"inducing_release": None, "state": "auto-managed",
                    "constraint": "latest", "reason": "x", "deterministic": False}}
    assert r.due_for_reevaluation(pins, latest={"foo": "9.9.9"}) == []


def test_matrix_includes_cpp_images():
    # #480: the exposure matrix must cover the published C++ images so their
    # installed tool versions are harvested alongside the other languages.
    images = _frozen_image_matrix()
    for image in ("prod-cpp-clang:20", "prod-cpp-clang:19",
                  "prod-cpp-gcc:14"):
        assert image in images


def test_harvest_parses_probe_output():
    def probe(image, tool):
        return "shellcheck 0.11.0" if tool == "shellcheck" else ""

    got = harvest_installed.harvest(["prod-base:latest"], ["shellcheck"], probe=probe)
    assert got["prod-base:latest"]["shellcheck"] == "0.11.0"


# --- #574: auto-managed drift is its own signal ----------------------------
# The report had no way to say "an auto-managed tool is behind", which is how
# five bump PRs stacked unnoticed for a month while trivy sat on 0.72.0.

AUTO = {"state": "auto-managed", "inducing_release": None,
        "constraint": "latest, auto-bumped daily", "reason": "x",
        "deterministic": False}


def test_auto_managed_behind_flags_unmerged_bump():
    pins = {"trivy": dict(AUTO)}
    got = r.auto_managed_behind(pins, pinned={"trivy": "0.72.0"},
                                latest={"trivy": "0.74.0"})
    assert got == [("trivy", "0.72.0", "0.74.0")]


def test_auto_managed_behind_silent_when_current():
    pins = {"trivy": dict(AUTO)}
    assert r.auto_managed_behind(pins, pinned={"trivy": "0.74.0"},
                                 latest={"trivy": "0.74.0"}) == []


def test_auto_managed_behind_ignores_non_auto_managed():
    # An `active` break-hold is BEHIND on purpose — that is what a hold is.
    # Flagging it here would duplicate (and contradict) due_for_reevaluation.
    pins = {"go-test-coverage": {"state": "active", "inducing_release": "2.18.4",
                                 "constraint": "==2.18.3 on Go 1.25", "reason": "x",
                                 "deterministic": True}}
    assert r.auto_managed_behind(pins, pinned={"go-test-coverage": "2.18.3"},
                                 latest={"go-test-coverage": "2.19.0"}) == []


def test_auto_managed_behind_skips_unknown_upstream():
    # Unresolvable upstream must never raise a false alarm.
    pins = {"trivy": dict(AUTO)}
    assert r.auto_managed_behind(pins, pinned={"trivy": "0.72.0"}, latest={}) == []


def test_two_signals_stay_separate():
    # The whole point of #574: a behind auto-managed tool is NOT "due for
    # re-evaluation", and vice versa. Regression guard on conflating them.
    pins = {"trivy": dict(AUTO)}
    assert r.due_for_reevaluation(pins, latest={"trivy": "0.74.0"}) == []
    assert r.auto_managed_behind(pins, pinned={"trivy": "0.72.0"},
                                 latest={"trivy": "0.74.0"})


def test_source_pins_takes_newest_when_tool_pinned_per_image():
    # go-test-coverage can be pinned per Go version (e.g. one hold per image). The
    # version-of-record is the newest pin; the older one is a deliberate hold.
    pinned = r.source_pins(DOCKER)
    assert pinned["trivy"]
    assert "." in pinned["trivy"]


def test_report_renders_behind_section():
    md = r.render(DOCKER, latest={}, installed={})
    assert "## Auto-managed tools behind the leading edge" in md


def test_behind_note_points_at_the_self_merging_refresh():
    # Refresh PRs merge themselves once CI passes (epic
    # vergil-project/.github#1168), on automation/upstream-refresh/<run-id>
    # branches, so a tool still behind means a run that failed or did not merge.
    md = r.render(DOCKER, latest={}, installed={})
    note = md.split("## Auto-managed tools behind the leading edge\n", 1)[1].split("\n- ", 1)[0]
    assert "merges itself once CI passes" in note
    assert "`automation/upstream-refresh/`" in note
    assert "never auto-merges" not in note
    assert "waiting on a human" not in note


def test_image_matrix_is_read_from_the_version_manifest():
    images = _frozen_image_matrix()
    assert images[0] == "prod-base:latest"
    # Every family in the manifest appears, including those the old hand-kept
    # list missed (ts-node).
    assert {"prod-python:3.14", "prod-cpp-gcc:14", "prod-ts-node:24"} <= set(images)
    assert len(images) == len(set(images))


def test_image_matrix_includes_every_toolchain(tmp_path):
    # vergil-containers#728: the toolchain images (manifest `toolchains:`) are
    # published like the language images, so the per-image harvest and the
    # exposure report must cover them too, every key at every version.
    seed = yaml.safe_load(frozen.MANIFEST.read_text())
    seed["toolchains"] = [
        {"key": "pkg-ubuntu", "build_arg": "UBUNTU_VERSION", "versions": ["26.04", "24.04"]},
        {"key": "pkg-rhel", "build_arg": "RHEL_VERSION", "versions": ["10", "9"]},
    ]
    (tmp_path / "versions").mkdir()
    (tmp_path / "versions" / "manifest.yml").write_text(yaml.safe_dump(seed))
    images = r._image_matrix("prod", tmp_path)
    assert images[-4:] == ["prod-pkg-ubuntu:26.04", "prod-pkg-ubuntu:24.04",
                           "prod-pkg-rhel:10", "prod-pkg-rhel:9"]
    # Every family image is still there, before the toolchains.
    assert images[:-4] == _frozen_image_matrix()
