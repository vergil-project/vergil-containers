import shutil
from pathlib import Path

import extract_pins
import check_pins
import generate_catalog
import resolve_toolchains as rt

DOCKER = Path(__file__).resolve().parent.parent


def _live_toolchains() -> rt.Toolchains:
    return rt.load_toolchains(DOCKER / "pins" / "toolchains.yml")


def test_extractor_finds_known_exact_pins():
    tools = {p.tool for p in extract_pins.extract(DOCKER)}
    # exact-version pins that survive the #418 audit: binary release-tarball
    # tools kept as mechanism pins (shellcheck, hadolint, opentofu) and the
    # security scanners deferred to #422 (trivy). These exercise every surviving
    # install idiom (ARG tarball, ARG binary, security tarball).
    assert "shellcheck" in tools
    assert "hadolint" in tools
    assert "opentofu" in tools
    assert "trivy" in tools


def test_extractor_drops_freed_package_manager_pins():
    # #418 freed the package-manager tools (npm/pip/uv/go install/cargo) by
    # dropping the version. They must no longer surface as exact pins, or
    # check_pins would false-flag their (now-deleted) pins.yml entries.
    #
    # golangci-lint was re-pinned for the Go 1.25 image by #569 and freed again
    # when #606 retired Go 1.25 (follow-up vergil-project/.github#403); a hold
    # lives exactly as long as the image that needs it. govulncheck and
    # goimports float on the remaining image too.
    #
    # uv still floats in the dev images (`pip install uv`), but the package
    # toolchain images install it as a checksum-verified release tarball, an
    # auto-managed mechanism pin (vergil-containers#728); see
    # test_uv_is_an_auto_managed_pin.
    #
    # cargo-deny and cargo-llvm-cov were freed here too, until epic
    # vergil-project/.github#1165 pinned them again as validation tools; see
    # test_pins_entries_for_rust_tools.
    tools = {p.tool for p in extract_pins.extract(DOCKER)}
    for freed in ("markdownlint-cli", "yamllint",
                  "mkdocs-material", "pyyaml",
                  "golangci-lint", "govulncheck", "goimports"):
        assert freed not in tools


def test_uv_is_an_auto_managed_pin():
    # vergil-containers#728: common/uv.dockerfile pins UV_VERSION for the
    # package toolchain images; the daily upstream refresh floats it.
    pins = {p.tool: p for p in extract_pins.extract(DOCKER)}
    assert pins["uv"].source == "common/uv.dockerfile"
    assert check_pins.load_pins(DOCKER)["uv"]["state"] == "auto-managed"


def test_cargo_nextest_is_an_auto_managed_pin():
    # vergil-containers#885: common/cargo-nextest.dockerfile pins
    # CARGO_NEXTEST_VERSION for the rust image; the daily upstream refresh
    # floats it.
    pins = {p.tool: p for p in extract_pins.extract(DOCKER)}
    assert pins["cargo-nextest"].source == "common/cargo-nextest.dockerfile"
    assert check_pins.load_pins(DOCKER)["cargo-nextest"]["state"] == "auto-managed"


def test_pins_entries_for_rust_tools():
    # Epic vergil-project/.github#1165 (spec §6.3): the Rust validation tools
    # are pinned in their own fragments, auto-managed, and the pins.yml header
    # records that this reverses the WS2 (#418) free.
    pins = {p.tool: p for p in extract_pins.extract(DOCKER)}
    documented = check_pins.load_pins(DOCKER)
    for tool in ("cargo-deny", "cargo-llvm-cov"):
        assert pins[tool].source == f"common/{tool}.dockerfile"
        assert documented[tool]["state"] == "auto-managed"
        assert documented[tool]["inducing_release"] is None
        assert "vergil-project/.github#1165" in documented[tool]["reason"]
    header = (DOCKER / "pins" / "pins.yml").read_text().split("\npins:", 1)[0]
    assert "REVERSED for the Rust validation tools by epic vergil-project/.github#1165" in header


def test_template_has_no_bare_cargo_install():
    # Every Rust tool comes from a pinned fragment; the template installs none
    # itself and includes all three.
    template = (DOCKER / "rust" / "Dockerfile.template").read_text()
    assert "cargo install" not in template
    for fragment in ("cargo-deny", "cargo-llvm-cov", "cargo-nextest"):
        assert f"\n# @include common/{fragment}.dockerfile\n" in template


def test_yq_is_an_auto_managed_pin():
    # vergil-containers#884: common/yq.dockerfile pins YQ_VERSION for base,
    # which every validation image is built on; the daily upstream refresh
    # floats it.
    pins = {p.tool: p for p in extract_pins.extract(DOCKER)}
    assert pins["yq"].source == "common/yq.dockerfile"
    assert check_pins.load_pins(DOCKER)["yq"]["state"] == "auto-managed"


def test_go_test_coverage_is_a_documented_pin():
    # #606: held at v2.19.0 on Go 1.26 (v2.20.0 needs Go 1.27). Guards the
    # pairing this suite exists to protect — an extracted pin with a matching
    # pins.yml justification.
    pins = {p.tool: p.version for p in extract_pins.extract(DOCKER)}
    assert pins.get("go-test-coverage") == "2.19.0"
    assert check_pins.load_pins(DOCKER)["go-test-coverage"]["state"] == "active"


def test_uv_tools_python_is_an_active_pin():
    # vergil-containers#1069: the uv tools (conan, gcovr) run on the Python minor
    # common/cpp-analysis.dockerfile names, held as a break-hold because lxml
    # 6.2.1 has no cp315 wheel. The extractor reports it as a minor pin, and
    # pins.yml justifies it as an active hold.
    pins = {p.tool: p for p in extract_pins.extract(DOCKER)}
    assert pins["uv-tools-python"].version == "3.14"
    assert pins["uv-tools-python"].source == "common/cpp-analysis.dockerfile"
    entry = check_pins.load_pins(DOCKER)["uv-tools-python"]
    assert entry["state"] == "active"
    assert entry["inducing_release"] == "lxml 6.2.1 / Python 3.15 core (#970)"
    assert "cp315" in entry["reason"]


def test_uv_tools_python_arg_is_the_only_minor_pin(tmp_path):
    # The minor-pin pattern names UV_TOOLS_PYTHON and nothing else: another
    # Python-minor ARG, a major-only UV_TOOLS_PYTHON and a minor written as an
    # x.y.z version are not pins, and the new pattern does not catch them.
    (tmp_path / "common").mkdir()
    (tmp_path / "common" / "x.dockerfile").write_text(
        "ARG UV_TOOLS_PYTHON=3.14\n"
        "ARG OTHER_PYTHON=3.14\n"
        "ARG NODE_MAJOR=22\n"
        "ARG PY_VERSION=3.14.2\n"
    )
    found = {(p.tool, p.version) for p in extract_pins.extract(tmp_path)}
    assert found == {("uv-tools-python", "3.14"), ("py", "3.14.2")}


def test_uv_tools_python_major_only_is_not_a_pin(tmp_path):
    (tmp_path / "common").mkdir()
    (tmp_path / "common" / "x.dockerfile").write_text("ARG UV_TOOLS_PYTHON=3\n")
    assert "uv-tools-python" not in {p.tool for p in extract_pins.extract(tmp_path)}


def test_extractor_excludes_major_only_matrix():
    tools = {p.tool for p in extract_pins.extract(DOCKER)}
    # NODE_MAJOR=22 and language matrix are least-specific, not exact pins
    assert "node" not in tools


def test_extractor_finds_conditional_shell_pin():
    # go-test-coverage's version lives in GTC_VERSION="v2.18.8", not inline @vX —
    # the shell-assignment pattern + _ALIASES must still surface it, or check_pins
    # would false-flag its pins.yml entry as stale and fail CI.
    tools = {p.tool for p in extract_pins.extract(DOCKER)}
    assert "go-test-coverage" in tools


def test_check_passes_when_every_pin_documented(tmp_path, monkeypatch):
    assert check_pins.main(DOCKER) == 0  # after Step 7 pins.yml is complete


def test_check_fails_on_undocumented_pin(tmp_path):
    # a fixture image dir with a pin but empty pins.yml. `tmp_path` mirrors the
    # real `docker/` layout: fragments under common/, catalog under pins/.
    (tmp_path / "common").mkdir()
    (tmp_path / "common" / "x.dockerfile").write_text("ARG FOO_VERSION=1.2.3\n")
    (tmp_path / "pins").mkdir()
    (tmp_path / "pins" / "pins.yml").write_text("pins: {}\n")
    assert check_pins.main(tmp_path) == 1


def _write_fixture(tmp_path, state):
    (tmp_path / "common").mkdir()
    (tmp_path / "common" / "x.dockerfile").write_text("ARG FOO_VERSION=1.2.3\n")
    (tmp_path / "pins").mkdir()
    (tmp_path / "pins" / "pins.yml").write_text(
        "pins:\n"
        f"  foo: {{constraint: latest, inducing_release: null, "
        f"deterministic: false, reason: r, state: {state}, tracking_issue: null}}\n"
    )
    # check_pins also checks the toolchain pins against the manifest: give the
    # fixture the live pair, which pins exactly what the manifest lists.
    (tmp_path / "versions").mkdir()
    shutil.copy2(DOCKER / "versions" / "manifest.yml", tmp_path / "versions" / "manifest.yml")
    shutil.copy2(DOCKER / "pins" / "toolchains.yml", tmp_path / "pins" / "toolchains.yml")


def test_check_accepts_auto_managed_state(tmp_path):
    # auto-managed (#435) is a legitimately pinned state; the gate must pass it.
    _write_fixture(tmp_path, "auto-managed")
    assert check_pins.main(tmp_path) == 0


def test_check_fails_on_unknown_state(tmp_path):
    # A typo'd or unmodelled state must fail loud — the reconciliation makes the
    # gate state-aware rather than silently accepting anything.
    _write_fixture(tmp_path, "bogus")
    assert check_pins.main(tmp_path) == 1


def test_auto_managed_is_a_valid_state():
    assert "auto-managed" in check_pins.VALID_STATES


def test_catalog_lists_every_documented_pin():
    md = generate_catalog.render(DOCKER, _live_toolchains())
    assert "| go-test-coverage |" in md
    assert "inducing" in md.lower()


def test_catalog_check_matches_committed_file():
    assert generate_catalog.render(DOCKER, _live_toolchains()) == (DOCKER / "pins" / "CATALOG.md").read_text()
