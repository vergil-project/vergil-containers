#!/usr/bin/env bash
# checks.sh — the ts-node image's build-time checks, its template's last RUN
# (epic vergil-project/.github#649, plan Task 13): base's invariants, the two
# base defaults ts-node keeps (python3 is the core Python, no pip), and the
# family's own checks. ts-node changes one default, node, so check_no_node is
# not rerun.
#
# The family checks:
#   - node on PATH is /usr/local/bin/node, the nodejs.org Node unpacked at
#     /opt/node/<NODE_MAJOR>, and is release TOOLCHAIN_VERSION of that major;
#   - npm and npx on PATH are that Node's;
#   - npm's global prefix is /usr, so `npm root -g` is /usr/lib/node_modules
#     (spec §5.3, §5.5);
#   - the family npm's bundled cross-spawn, where the npm carries one (Node 22),
#     is 7.1.0 or later in 7, and its tar is 7.5.24 or later in 7, the copies
#     the template overrides;
#   - markdownlint on PATH is still base's wrapper, which runs on the core Node
#     at /opt/vergil/node/<core-major>, never on the family's;
#   - the image's TypeScript tool, prettier, runs on the family's Node.
#
# Usage: checks.sh   (as root, at image build, with NODE_MAJOR and
# TOOLCHAIN_VERSION set, as the template's build args are, and base's
# checks-invariants.sh and checks-defaults.sh at /usr/local/lib/vergil/checks/,
# or in VERGIL_CHECKS_DIR)
set -uo pipefail

dir="${VERGIL_CHECKS_DIR:-/usr/local/lib/vergil/checks}"
major="${NODE_MAJOR:-}"
version="${TOOLCHAIN_VERSION:-}"
node_dir="/opt/node/${major}"

failed=()

# report <status> <name>: record one check's result, from its exit status.
report() {
  if [ "$1" -eq 0 ]; then
    echo "checks-ts-node: ok   $2"
  else
    echo "checks-ts-node: FAIL $2" >&2
    failed+=("$2")
  fi
}

say() {
  echo "checks-ts-node:      $*" >&2
}

build_args_set() {
  local rc=0
  [[ "${major}" =~ ^[0-9]+$ ]] || {
    say "NODE_MAJOR is '${major}', want a major such as 24"
    rc=1
  }
  [[ "${version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || {
    say "TOOLCHAIN_VERSION is '${version}', want a release such as 24.11.1"
    rc=1
  }
  return "${rc}"
}

# on_path <command> <want>: the command resolves to /usr/local/bin/<command>,
# a link to <want>.
on_path() {
  local cmd="$1" want="$2" entry
  entry="$(command -v "${cmd}")" || {
    say "${cmd} is not on PATH"
    return 1
  }
  [ "${entry}" = "/usr/local/bin/${cmd}" ] || {
    say "${cmd} resolves to ${entry}, want /usr/local/bin/${cmd}"
    return 1
  }
  [ "$(readlink -f "${entry}")" = "$(readlink -f "${want}")" ] || {
    say "/usr/local/bin/${cmd} resolves to $(readlink -f "${entry}"), want ${want}"
    return 1
  }
}

node_is_the_pinned_release() {
  local got
  on_path node "${node_dir}/bin/node" || return 1
  got="$(node --version)" || return 1
  [ "${got}" = "v${version}" ] || {
    say "node is ${got}, want v${version}"
    return 1
  }
  case "${version}" in
    "${major}".*) ;;
    *)
      say "TOOLCHAIN_VERSION ${version} is not a release of Node ${major}"
      return 1
      ;;
  esac
}

npm_and_npx_are_the_family_nodes() {
  local rc=0
  on_path npm "${node_dir}/bin/npm" || rc=1
  on_path npx "${node_dir}/bin/npx" || rc=1
  npm --version >/dev/null || {
    say "'npm --version' failed"
    rc=1
  }
  npx --version >/dev/null || {
    say "'npx --version' failed"
    rc=1
  }
  return "${rc}"
}

npm_global_prefix_is_usr() {
  local rc=0 got
  got="$(npm prefix -g)" || return 1
  [ "${got}" = /usr ] || {
    say "npm prefix -g is '${got}', want /usr"
    rc=1
  }
  got="$(npm root -g)" || return 1
  [ "${got}" = /usr/lib/node_modules ] || {
    say "npm root -g is '${got}', want /usr/lib/node_modules"
    rc=1
  }
  return "${rc}"
}

# bundled_npm_dependency_is_current <name> <min-minor> <min-patch>: the family
# npm's copy of <name> is 7.<min-minor>.<min-patch> or later in the 7 series, and
# loads on the family Node (the template overrides both, a known departure from
# spec §5.8; issue vergil-project/vergil-containers#1085).
bundled_npm_dependency_is_current() {
  local name="$1" min_minor="$2" min_patch="$3" dir got
  dir="${node_dir}/lib/node_modules/npm/node_modules/${name}"
  [ -f "${dir}/package.json" ] || {
    say "no ${dir}/package.json"
    return 1
  }
  got="$("${node_dir}/bin/node" -p "require('${dir}/package.json').version")" || {
    say "could not read the version from ${dir}/package.json"
    return 1
  }
  if ! [[ "${got}" =~ ^7\.([0-9]+)\.([0-9]+)$ ]] ||
    [ "${BASH_REMATCH[1]}" -lt "${min_minor}" ] ||
    { [ "${BASH_REMATCH[1]}" -eq "${min_minor}" ] && [ "${BASH_REMATCH[2]}" -lt "${min_patch}" ]; }; then
    say "the bundled npm's ${name} is ${got}, want 7.${min_minor}.${min_patch} or later in 7"
    return 1
  fi
  "${node_dir}/bin/node" -e "require('${dir}')" || {
    say "the bundled npm's ${name} does not load"
    return 1
  }
}

# bundled_npm_cross_spawn_is_current: the family npm carries no cross-spawn on
# Node 24 and 26, so there is nothing to check there; where it carries one, the
# copy must be current (bundled_npm_dependency_is_current).
bundled_npm_cross_spawn_is_current() {
  local dir="${node_dir}/lib/node_modules/npm/node_modules/cross-spawn"
  if [ ! -e "${dir}" ]; then
    say "the bundled npm has no cross-spawn, so there is nothing to check"
    return 0
  fi
  bundled_npm_dependency_is_current cross-spawn 1 0
}

bundled_npm_tar_is_current() {
  bundled_npm_dependency_is_current tar 5 24
}

markdownlint_is_the_core_wrapper() {
  local entry
  entry="$(command -v markdownlint)" || {
    say "markdownlint is not on PATH"
    return 1
  }
  [ "${entry}" = /usr/local/bin/markdownlint ] || {
    say "markdownlint resolves to ${entry}, want base's wrapper /usr/local/bin/markdownlint"
    return 1
  }
  if grep -q "${node_dir}/" "${entry}"; then
    say "${entry} names the family Node ${node_dir}"
    return 1
  fi
  markdownlint --version >/dev/null || {
    say "'markdownlint --version' failed"
    return 1
  }
}

# The image's own TypeScript tool, prettier
# (common/typescript-analysis.dockerfile). The repo-declared tools (tsc,
# eslint, vitest) are not the image's: the smoke test asserts their absence.
typescript_tools_run() {
  prettier --version >/dev/null || {
    say "'prettier --version' failed"
    return 1
  }
}

rc=0
"${dir}/checks-invariants.sh" || rc=1
"${dir}/checks-defaults.sh" check_python3_is_core check_no_pip || rc=1

build_args_set
report "$?" "NODE_MAJOR and TOOLCHAIN_VERSION set"
node_is_the_pinned_release
report "$?" "node is the pinned release at ${node_dir}"
npm_and_npx_are_the_family_nodes
report "$?" "npm and npx are the family Node's"
npm_global_prefix_is_usr
report "$?" "npm's global prefix is /usr"
bundled_npm_cross_spawn_is_current
report "$?" "the family npm carries cross-spawn 7.1.0 or later"
bundled_npm_tar_is_current
report "$?" "the family npm carries tar 7.5.24 or later"
markdownlint_is_the_core_wrapper
report "$?" "markdownlint is base's wrapper on the core Node"
typescript_tools_run
report "$?" "the image's TypeScript tool runs"

if [ "${#failed[@]}" -gt 0 ]; then
  echo "checks-ts-node: ${#failed[@]} check(s) failed:" >&2
  printf '  - %s\n' "${failed[@]}" >&2
  rc=1
else
  echo "checks-ts-node: all family checks passed"
fi
if [ "${rc}" -ne 0 ]; then
  echo "checks: ts-node's checks failed" >&2
fi
exit "${rc}"
