#!/usr/bin/env bash
# checks-invariants.sh — the build-time checks every image built on base keeps
# (epic vergil-project/.github#649, spec §5.2 and §5.2.1). base copies it to
# /usr/local/lib/vergil/checks/, so base and every language image built on it
# run the same file unchanged as part of their last RUN.
#
# It reads the core series and the core Python's directory from base's ENV
# (VERGIL_CORE_PYTHON, VERGIL_CORE_PYTHON_DIR, VERGIL_CORE_NODE_MAJOR), never
# from a build arg: a build ARG does not carry into a child image. Every check
# runs and reports, then the script exits 1 if any failed, naming each.
#
# The checks:
#   - no package toolchain marker; /etc/os-release is Ubuntu 24.04;
#   - DEBIAN_FRONTEND=noninteractive and TZ=Etc/UTC are in the environment, so
#     no apt call prompts (vergil-project/vergil-containers#1060);
#   - the core Python is a uv-managed, released Python of the core series
#     under VERGIL_CORE_PYTHON_DIR, found as the vergil-tooling installs find
#     it (--managed-python, that directory as UV_PYTHON_INSTALL_DIR, downloads
#     off: epic vergil-project/.github#1350, spec §4.4), and imports tomllib;
#   - /usr/local/bin/python3 exists and imports tomllib (the standard library
#     is all it promises, spec §5.5);
#   - each core tool runs, mike --help, a material-themed fixture builds, and
#     markdownlint runs;
#   - each release tool runs, createrepo_c, rpm, rpmkeys, rpmsign, dpkg-deb,
#     gpg and gh --version, the tools the package index and release work run
#     (epic vergil-project/.github#1934);
#   - a throwaway rpm is signed by rpmsign with a throwaway GPG key (the gpg
#     on PATH as __gpg), its signature checks with rpmkeys --checksig against
#     a private rpm database, and createrepo_c indexes a directory holding it
#     (vergil-containers#1078: --version alone passed while signing failed);
#   - yq is mikefarah's Go yq and reads a value from YAML
#     (vergil-project/vergil-containers#884);
#   - d2 is the pinned 0.10.1 and renders 'a -> b' from stdin to an elk SVG
#     on stdout, starting with '<?xml' (epic vergil-project/.github#2053);
#   - a real semgrep scan passes through both entry points, semgrep and
#     pysemgrep: one inline rule against one file, exit 0 and one finding
#     (vergil-project/vergil-containers#825: `semgrep --version` passed while
#     every scan crashed);
#   - each core tool runs on its core runtime: every uv tool environment's
#     interpreter is under VERGIL_CORE_PYTHON_DIR (for a wrapped entry point,
#     the one it execs), and the markdownlint wrapper names
#     /opt/vergil/node/<core-major>/bin/node;
#   - the core Node's bundled npm carries cross-spawn 7.1.0 or later in 7, the
#     copy core-node.dockerfile overrides, and tar 7.5.24 or later in 7, the
#     copy it overrides too;
#   - no vergil apt source, signing key or package is present, so no image
#     build reads the vergil package repository (spec §4.4), and apt-get
#     update passes.
#
# Usage: checks-invariants.sh   (as root, at image build)
set -uo pipefail

core_python="${VERGIL_CORE_PYTHON:-}"
core_python_dir="${VERGIL_CORE_PYTHON_DIR:-}"
core_node_major="${VERGIL_CORE_NODE_MAJOR:-}"
core_node_bin="/opt/vergil/node/${core_node_major}/bin/node"

# The uv tools base installs, by the entry point each puts in /usr/local/bin.
# semgrep and pysemgrep are wrappers that exec their entry points in the tool
# environment (common/core-tools.dockerfile); the rest are uv's links.
uv_tools=(yamllint ansible-lint semgrep pysemgrep mkdocs mike)

failed=()

# check <name> <function>: run one check, record it if it fails.
check() {
  local name="$1"
  shift
  if "$@"; then
    echo "checks-invariants: ok   ${name}"
  else
    echo "checks-invariants: FAIL ${name}" >&2
    failed+=("${name}")
  fi
}

say() {
  echo "checks-invariants:      $*" >&2
}

core_env_set() {
  local rc=0
  [[ "${core_python}" =~ ^[0-9]+\.[0-9]+$ ]] || {
    say "VERGIL_CORE_PYTHON is '${core_python}', want a series such as 3.15"
    rc=1
  }
  [[ "${core_python_dir}" == /* ]] || {
    say "VERGIL_CORE_PYTHON_DIR is '${core_python_dir}', want an absolute path"
    rc=1
  }
  [[ "${core_node_major}" =~ ^[0-9]+$ ]] || {
    say "VERGIL_CORE_NODE_MAJOR is '${core_node_major}', want a major such as 22"
    rc=1
  }
  return "${rc}"
}

# apt_env_noninteractive: DEBIAN_FRONTEND and TZ are persisted in the
# environment, so no apt call prompts (vergil-containers#1060).
apt_env_noninteractive() {
  local rc=0
  [ "${DEBIAN_FRONTEND:-}" = noninteractive ] || {
    say "DEBIAN_FRONTEND is '${DEBIAN_FRONTEND:-}', want noninteractive"
    rc=1
  }
  [ "${TZ:-}" = Etc/UTC ] || {
    say "TZ is '${TZ:-}', want Etc/UTC"
    rc=1
  }
  return "${rc}"
}

no_package_toolchain_marker() {
  [ ! -e /etc/vergil/package-toolchain ] || {
    say "/etc/vergil/package-toolchain exists: base removes it in its first layer"
    return 1
  }
}

os_is_ubuntu_2404() {
  if ! grep -qx 'ID=ubuntu' /etc/os-release || ! grep -qx 'VERSION_ID="24.04"' /etc/os-release; then
    say "/etc/os-release is $(grep -E '^(ID|VERSION_ID)=' /etc/os-release | tr '\n' ' '), want ID=ubuntu VERSION_ID=\"24.04\""
    return 1
  fi
}

# python_series <interpreter>: its X.Y.
python_series() {
  "$1" -c 'import sys; print("%d.%d" % sys.version_info[:2])'
}

# core_python_bin: the core Python as the vergil-tooling installs find it, a
# uv-managed one under VERGIL_CORE_PYTHON_DIR, with no download.
core_python_bin() {
  env -u UV_PYTHON -u UV_PYTHON_PREFERENCE -u UV_NO_MANAGED_PYTHON \
    UV_PYTHON_INSTALL_DIR="${core_python_dir}" UV_PYTHON_DOWNLOADS=never \
    uv python find --no-config --managed-python "${core_python}"
}

core_python_is_core_series() {
  local bin got
  [ -d "${core_python_dir}" ] || {
    say "VERGIL_CORE_PYTHON_DIR '${core_python_dir}' is not a directory"
    return 1
  }
  bin="$(core_python_bin)" || {
    say "uv finds no managed Python ${core_python} in ${core_python_dir}"
    return 1
  }
  case "$(readlink -f "${bin}")" in
    "${core_python_dir}"/*) ;;
    *)
      say "uv's managed Python ${core_python} is ${bin}, not under ${core_python_dir}/"
      return 1
      ;;
  esac
  got="$(python_series "${bin}")" || return 1
  [ "${got}" = "${core_python}" ] || {
    say "${bin} is Python ${got}, want ${core_python}"
    return 1
  }
  # A released patch, never a pre-release such as 3.15.0rc3, which the setup
  # action refuses (vergil-project/vergil-actions#1331).
  got="$("${bin}" -c 'import sys; print(sys.version_info.releaselevel)')" || return 1
  [ "${got}" = final ] || {
    say "${bin} is a ${got} release of Python ${core_python}, want a final release"
    return 1
  }
  "${bin}" -c 'import tomllib' || {
    say "${bin} cannot import tomllib"
    return 1
  }
  say "core Python: $("${bin}" --version) at ${bin}"
}

python3_imports_tomllib() {
  [ -x /usr/local/bin/python3 ] || {
    say "no /usr/local/bin/python3"
    return 1
  }
  /usr/local/bin/python3 -c 'import tomllib' || {
    say "/usr/local/bin/python3 cannot import tomllib"
    return 1
  }
}

core_tools_run() {
  local rc=0 tool
  for tool in yamllint ansible-lint semgrep mkdocs markdownlint; do
    "${tool}" --version >/dev/null || {
      say "'${tool} --version' failed"
      rc=1
    }
  done
  mike --help >/dev/null || {
    say "'mike --help' failed"
    rc=1
  }
  # ansible-lint warns that the setup is broken when its environment's bin is
  # not on PATH, unless the environment is under a uv/tools directory.
  if grep -q 'PATH altered' < <(ansible-lint --version 2>&1); then
    say "ansible-lint warns that PATH was altered: its environment is not under a uv/tools directory"
    rc=1
  fi
  return "${rc}"
}

# rpm_step <log> <step> <command...>: run one step of the rpm check with its
# output in <log>. A step that fails is named, with the end of its output.
rpm_step() {
  local log="$1" step="$2" status=0
  shift 2
  "$@" >"${log}" 2>&1 || status=$?
  [ "${status}" -eq 0 ] && return 0
  say "rpm signing check: ${step} failed (exit ${status}); its last lines:"
  tail -n 5 "${log}" | sed 's/^/    /' >&2
  return 1
}

# rpm_sign_steps <work>: in the work directory, a throwaway passphrase-less GPG
# key in its own GNUPGHOME signs a minimal .rpm with rpmsign, rpmkeys checks
# that signature against a private rpm database, and createrepo_c indexes a
# directory holding the rpm. Each step that fails returns 1 at once, naming it.
rpm_sign_steps() {
  local work="$1" gnupg top spec rpm pub db repo gpg_bin got
  local signer="Vergil Invariant"
  gnupg="${work}/gnupg"
  top="${work}/top"
  spec="${top}/SPECS/vergil-invariant.spec"
  rpm="${top}/RPMS/noarch/vergil-invariant-1-1.noarch.rpm"
  pub="${work}/public.asc"
  db="${work}/rpmdb"
  repo="${work}/repo"
  gpg_bin="$(command -v gpg)" || {
    say "rpm signing check: gpg is not on PATH, so rpmsign has no __gpg"
    return 1
  }
  mkdir -m 700 "${gnupg}" || {
    say "rpm signing check: could not make ${gnupg}"
    return 1
  }
  mkdir -p "${top}/SPECS" "${db}" "${repo}" || {
    say "rpm signing check: could not make the rpm, database and repository directories"
    return 1
  }
  rpm_step "${work}/keygen.log" "generating the throwaway key" \
    env GNUPGHOME="${gnupg}" gpg --batch --quiet --passphrase '' \
    --quick-generate-key "${signer} <invariant@example.invalid>" rsa2048 sign never || return 1
  printf '%s\n' 'Name: vergil-invariant' 'Version: 1' 'Release: 1' \
    'Summary: throwaway package for the release tools check' 'License: MIT' \
    'BuildArch: noarch' '%description' 'A throwaway package for the release tools check.' \
    '%files' >"${spec}" || {
    say "rpm signing check: could not write ${spec}"
    return 1
  }
  rpm_step "${work}/rpmbuild.log" "building the throwaway .rpm" \
    rpmbuild --quiet --define "_topdir ${top}" -bb "${spec}" || return 1
  [ -f "${rpm}" ] || {
    say "rpm signing check: rpmbuild wrote no ${rpm}"
    return 1
  }
  # The rpm's own __gpg (Ubuntu's gpg2) may be absent: name the one on PATH.
  rpm_step "${work}/rpmsign.log" "signing the .rpm with rpmsign" \
    env GNUPGHOME="${gnupg}" rpmsign --define "__gpg ${gpg_bin}" \
    --define "_gpg_name ${signer}" --addsign "${rpm}" || return 1
  env GNUPGHOME="${gnupg}" gpg --armor --export "${signer}" >"${pub}" || {
    say "rpm signing check: exporting the throwaway public key failed"
    return 1
  }
  [ -s "${pub}" ] || {
    say "rpm signing check: the exported public key is empty"
    return 1
  }
  rpm_step "${work}/import.log" "importing the public key into the private rpm database" \
    rpmkeys --dbpath "${db}" --import "${pub}" || return 1
  rpm_step "${work}/checksig.log" "checking the signature with rpmkeys --checksig" \
    rpmkeys --dbpath "${db}" --checksig "${rpm}" || return 1
  # An unsigned rpm checks as "digests OK"; only a signature that verified says
  # "signatures OK" too, so the exit status alone is not enough.
  grep -F -q 'digests signatures OK' "${work}/checksig.log" || {
    got="$(tail -n 5 "${work}/checksig.log")"
    say "rpm signing check: rpmkeys --checksig did not report 'digests signatures OK'; its last lines:"
    printf '%s\n' "${got}" | sed 's/^/    /' >&2
    return 1
  }
  cp "${rpm}" "${repo}/" || {
    say "rpm signing check: could not copy the signed .rpm into ${repo}"
    return 1
  }
  rpm_step "${work}/createrepo.log" "indexing the directory with createrepo_c" \
    createrepo_c --quiet "${repo}" || return 1
  [ -f "${repo}/repodata/repomd.xml" ] || {
    say "rpm signing check: createrepo_c wrote no ${repo}/repodata/repomd.xml"
    return 1
  }
}

# rpm_sign_cleanup <work>: stop the gpg-agent the throwaway key started, then
# remove the work directory with the key material in it.
rpm_sign_cleanup() {
  local work="$1" rc=0
  if [ -d "${work}/gnupg" ]; then
    env GNUPGHOME="${work}/gnupg" gpgconf --kill all || {
      say "rpm signing check: could not stop the gpg-agent of the throwaway key"
      rc=1
    }
  fi
  rm -rf "${work}" || {
    say "rpm signing check: could not remove ${work}, which holds the throwaway key"
    rc=1
  }
  return "${rc}"
}

# rpm_sign_verifies: the rpm signing and indexing check, run in a fresh work
# directory that is removed on every path (rpm_sign_cleanup).
rpm_sign_verifies() {
  local work rc=0
  work="$(mktemp -d)" || {
    say "rpm signing check: mktemp -d failed, so no throwaway key was made"
    return 1
  }
  rpm_sign_steps "${work}" || rc=1
  rpm_sign_cleanup "${work}" || rc=1
  return "${rc}"
}

# release_tools_run: each release tool runs. Every tool is tried, so one
# failure does not hide the others; each that does not run is named. Then a
# throwaway rpm is signed and verified, and indexed by createrepo_c: a tool
# that runs but cannot sign (rpmsign with no gpg) fails the build.
release_tools_run() {
  local rc=0 tool
  for tool in createrepo_c rpm rpmkeys rpmsign dpkg-deb gpg gh; do
    "${tool}" --version >/dev/null || {
      say "${tool} does not run"
      rc=1
    }
  done
  rpm_sign_verifies || rc=1
  return "${rc}"
}

# yq_is_mikefarahs: yq is mikefarah's Go yq, the one the GitHub-hosted runners
# carry (vergil-containers#884), and reads a value from YAML. The Python yq of
# the same name would print a different --version and need jq's syntax.
yq_is_mikefarahs() {
  local got
  got="$(yq --version)" || {
    say "'yq --version' failed"
    return 1
  }
  case "${got}" in
    *mikefarah/yq*) ;;
    *)
      say "'yq --version' is '${got}', want mikefarah/yq"
      return 1
      ;;
  esac
  got="$(printf 'a:\n  b: 42\n' | yq '.a.b')" || {
    say "yq could not read .a.b from a YAML document"
    return 1
  }
  [ "${got}" = 42 ] || {
    say "yq read .a.b as '${got}', want 42"
    return 1
  }
}

# d2_runs: d2 is the pinned 0.10.1 (docker/common/d2.dockerfile), and renders a
# one-line source from stdin to an SVG on stdout with its elk layout, the
# layout the fleet's diagrams use (epic vergil-project/.github#2053, spec
# §7.3). Its render is trusted, not tested beyond the SVG header: this check
# proves the binary runs and the stdin-to-stdout path works.
d2_runs() {
  local got svg
  got="$(d2 --version)" || {
    say "'d2 --version' failed"
    return 1
  }
  [ "${got}" = v0.10.1 ] || {
    say "'d2 --version' is '${got}', want v0.10.1"
    return 1
  }
  svg="$(printf 'a -> b\n' | d2 --layout elk - -)" || {
    say "d2 could not render 'a -> b' from stdin to stdout with --layout elk"
    return 1
  }
  case "${svg}" in
    '<?xml'*) ;;
    *)
      say "d2's render does not start with '<?xml'"
      return 1
      ;;
  esac
}

material_fixture_builds() {
  local dir rc=0
  dir="$(mktemp -d)" || return 1
  mkdir -p "${dir}/docs"
  printf '%s\n' 'site_name: vergil base check' 'theme:' '  name: material' \
    'markdown_extensions:' '  - admonition' '  - pymdownx.superfences' >"${dir}/mkdocs.yml"
  printf '%s\n' '# Fixture' '' '!!! note' '    A material-themed page.' >"${dir}/docs/index.md"
  if ! (cd "${dir}" && NO_MKDOCS_2_WARNING=1 mkdocs build --quiet --strict --site-dir "${dir}/site"); then
    say "mkdocs build of the material fixture failed"
    rc=1
  elif ! grep -q 'md-header' "${dir}/site/index.html"; then
    say "the fixture's index.html is not material-themed (no md-header)"
    rc=1
  fi
  rm -rf "${dir}"
  return "${rc}"
}

# semgrep_scan_finds: one inline rule (`echo $X`, bash) against one `echo hi`
# file, run through each semgrep entry point with no metrics, no version check
# and no network rule pack, must exit 0 with exactly one finding.
semgrep_scan_finds() {
  local dir rc=0 tool status got
  dir="$(mktemp -d)" || return 1
  mkdir -p "${dir}/src"
  # SC2016: the rule's $X is semgrep's metavariable, written literally.
  # shellcheck disable=SC2016
  printf '%s\n' 'rules:' '  - id: vergil-check-echo' '    pattern: echo $X' \
    '    message: an echo' '    languages: [bash]' '    severity: INFO' >"${dir}/rule.yml"
  printf '%s\n' '#!/bin/sh' 'echo hi' >"${dir}/src/hello.sh"
  for tool in semgrep pysemgrep; do
    status=0
    "${tool}" scan --metrics=off --disable-version-check --config "${dir}/rule.yml" \
      --json --output "${dir}/${tool}.json" "${dir}/src" >"${dir}/${tool}.log" 2>&1 || status=$?
    if [ "${status}" -ne 0 ]; then
      say "'${tool} scan' of the fixture exited ${status}; its last lines:"
      tail -n 5 "${dir}/${tool}.log" | sed 's/^/    /' >&2
      rc=1
      continue
    fi
    got="$(jq '.results | length' "${dir}/${tool}.json")" || {
      say "'${tool} scan' wrote no readable JSON to ${dir}/${tool}.json"
      rc=1
      continue
    }
    [ "${got}" = 1 ] || {
      say "'${tool} scan' of the fixture found ${got} result(s), want 1"
      rc=1
    }
  done
  rm -rf "${dir}"
  return "${rc}"
}

# entry_target <entry>: the file an entry point runs: what a wrapper's exec
# line names, else what the link resolves to.
entry_target() {
  local target
  target="$(sed -n 's/^exec \([^ ]*\) .*/\1/p' "$1")"
  readlink -f "${target:-$1}"
}

uv_tools_on_core_python() {
  local rc=0 tool entry real cfg home
  [ -n "${core_python_dir}" ] || {
    say "VERGIL_CORE_PYTHON_DIR is not set"
    return 1
  }
  for tool in "${uv_tools[@]}"; do
    entry="$(command -v "${tool}")" || {
      say "${tool} is not on PATH"
      rc=1
      continue
    }
    [ "${entry}" = "/usr/local/bin/${tool}" ] || {
      say "${tool} resolves to ${entry}, want /usr/local/bin/${tool}"
      rc=1
      continue
    }
    real="$(entry_target "${entry}")"
    cfg="$(dirname "$(dirname "${real}")")/pyvenv.cfg"
    home="$(sed -n 's/^home *= *//p' "${cfg}" 2>/dev/null)"
    case "${home}" in
      "${core_python_dir}"/*) ;;
      *)
        say "${tool} (${real}) runs on '${home:-no pyvenv.cfg at ${cfg}}', want ${core_python_dir}/"
        rc=1
        ;;
    esac
  done
  return "${rc}"
}

markdownlint_on_core_node() {
  local got
  if ! grep -q "^exec ${core_node_bin} " /usr/local/bin/markdownlint 2>/dev/null; then
    say "/usr/local/bin/markdownlint does not run ${core_node_bin}"
    return 1
  fi
  got="$("${core_node_bin}" --version)" || return 1
  case "${got}" in
    "v${core_node_major}".*) ;;
    *)
      say "${core_node_bin} is ${got}, want Node ${core_node_major}"
      return 1
      ;;
  esac
}

# bundled_npm_cross_spawn_is_current: the cross-spawn the core Node's bundled npm
# carries is 7.1.0 or later in the 7 series (core-node.dockerfile overrides it).
bundled_npm_cross_spawn_is_current() {
  local pkg got
  pkg="/opt/vergil/node/${core_node_major}/lib/node_modules/npm/node_modules/cross-spawn/package.json"
  [ -f "${pkg}" ] || {
    say "no ${pkg}"
    return 1
  }
  got="$("${core_node_bin}" -p "require('${pkg}').version")" || {
    say "could not read the version from ${pkg}"
    return 1
  }
  [[ "${got}" =~ ^7\.([0-9]+)\.[0-9]+$ ]] && [ "${BASH_REMATCH[1]}" -ge 1 ] || {
    say "the bundled npm's cross-spawn is ${got}, want 7.1.0 or later in 7"
    return 1
  }
}

# bundled_npm_tar_is_current: the tar the core Node's bundled npm carries is
# 7.5.24 or later in the 7 series (core-node.dockerfile overrides it), and loads.
bundled_npm_tar_is_current() {
  local dir got
  dir="/opt/vergil/node/${core_node_major}/lib/node_modules/npm/node_modules/tar"
  [ -f "${dir}/package.json" ] || {
    say "no ${dir}/package.json"
    return 1
  }
  got="$("${core_node_bin}" -p "require('${dir}/package.json').version")" || {
    say "could not read the version from ${dir}/package.json"
    return 1
  }
  if ! [[ "${got}" =~ ^7\.([0-9]+)\.([0-9]+)$ ]] ||
    [ "${BASH_REMATCH[1]}" -lt 5 ] ||
    { [ "${BASH_REMATCH[1]}" -eq 5 ] && [ "${BASH_REMATCH[2]}" -lt 24 ]; }; then
    say "the bundled npm's tar is ${got}, want 7.5.24 or later in 7"
    return 1
  fi
  "${core_node_bin}" -e "require('${dir}')" || {
    say "the bundled npm's tar does not load"
    return 1
  }
}

# no_vergil_apt: no vergil apt source, signing key or package: no file named
# vergil* among the apt sources and keyrings, no apt source naming the vergil
# package repository, and no vergil-* package installed.
no_vergil_apt() {
  local rc=0 path named pkgs
  for path in /etc/apt/sources.list.d/vergil* /etc/apt/keyrings/vergil* /usr/share/keyrings/vergil*; do
    [ ! -e "${path}" ] || {
      say "${path} is present"
      rc=1
    }
  done
  named="$(grep -rls 'vergil-project\.github\.io' /etc/apt/sources.list /etc/apt/sources.list.d)"
  [ -z "${named}" ] || {
    say "apt sources name the vergil package repository: ${named//$'\n'/ }"
    rc=1
  }
  # SC2016: the dpkg-query format is dpkg-query's, written literally.
  # shellcheck disable=SC2016
  pkgs="$(dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' 'vergil-*' 2>/dev/null | awk '$1 == "ii" { print $2 }')"
  [ -z "${pkgs}" ] || {
    say "vergil packages are installed: ${pkgs//$'\n'/ }"
    rc=1
  }
  return "${rc}"
}

apt_update_passes() {
  local rc=0
  apt-get update >/dev/null || {
    say "apt-get update failed"
    rc=1
  }
  rm -rf /var/lib/apt/lists/*
  return "${rc}"
}

check "core series set in ENV" core_env_set
check "DEBIAN_FRONTEND and TZ set in ENV" apt_env_noninteractive
check "no package toolchain marker" no_package_toolchain_marker
check "Ubuntu 24.04" os_is_ubuntu_2404
check "core Python is uv-managed under VERGIL_CORE_PYTHON_DIR" core_python_is_core_series
check "/usr/local/bin/python3 imports tomllib" python3_imports_tomllib
check "core tools run" core_tools_run
check "release tools run" release_tools_run
check "yq is mikefarah's and reads YAML" yq_is_mikefarahs
check "d2 is 0.10.1 and renders stdin to an elk SVG" d2_runs
check "material fixture builds" material_fixture_builds
check "semgrep scan finds the fixture's one result" semgrep_scan_finds
check "uv tools run on the core Python" uv_tools_on_core_python
check "markdownlint runs on the core Node" markdownlint_on_core_node
check "the core Node's bundled npm carries cross-spawn 7.1.0 or later" bundled_npm_cross_spawn_is_current
check "the core Node's bundled npm carries tar 7.5.24 or later" bundled_npm_tar_is_current
check "no vergil apt source, keyring or package" no_vergil_apt
check "apt-get update passes" apt_update_passes

if [ "${#failed[@]}" -gt 0 ]; then
  echo "checks-invariants: ${#failed[@]} check(s) failed:" >&2
  printf '  - %s\n' "${failed[@]}" >&2
  exit 1
fi
echo "checks-invariants: all checks passed"
