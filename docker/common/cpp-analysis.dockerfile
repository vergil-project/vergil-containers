# --- Shared C++ analysis toolset (compiler-agnostic) -------------------------
# The compiler-agnostic analysis layer every C++ image carries, regardless of
# which compiler family (clang/gcc) it ships (spec vergil-project/.github#207
# §3.6, §4). It is the "shared base layer" of plan T1, expressed as an @include
# fragment so that both C++ families carry the same layer: docker/cpp-clang and
# docker/cpp-gcc include it. Its LLVM tools source is apt.llvm.org's noble suite,
# for the images built on base (Ubuntu 24.04, epic vergil-project/.github#649).
#
# Pinning: these tools follow the repo-wide floating doctrine (epic
# vergil-project/.github#155). cmake/cppcheck are fixed by the image's
# distribution release (noble's: cmake 3.28.3, cppcheck 2.13.0, which the
# checks.sh of both cpp-clang and cpp-gcc assert); clang-format/clang-tidy are
# fixed by the LLVM apt channel major (CLANG_TOOLS_VERSION); conan/gcovr float on
# their leading edge like every other uv-installed tool — none of those is an
# exact x.y.z pin. The one pin here is the Python minor the uv tools run on
# (UV_TOOLS_PYTHON, below), which docker/pins/pins.yml holds as uv-tools-python.
ARG CLANG_TOOLS_VERSION=20

# clang-format / clang-tidy come from the official LLVM apt channel so the
# lint/format tools track a known-stable, prebuilt major (never built from
# source — spec §3.5). The snapshot GPG key signs every llvm-toolchain channel.
# update-alternatives also exposes the unversioned run-clang-tidy driver (shipped
# by the clang-tidy package as run-clang-tidy-${CLANG_TOOLS_VERSION}) so the LINT
# command resolves `run-clang-tidy` without a version suffix (issue #487).
# Every apt-get from here on fetches from apt.llvm.org, so it runs through
# llvm-apt-get (IPv4 only, with retries; see common/llvm-apt).
# @include common/llvm-apt.dockerfile

RUN curl -fsSL --retry 5 --retry-all-errors --retry-delay 2 \
      https://apt.llvm.org/llvm-snapshot.gpg.key \
      -o /etc/apt/trusted.gpg.d/apt.llvm.org.asc && \
    echo "deb http://apt.llvm.org/noble/ llvm-toolchain-noble-${CLANG_TOOLS_VERSION} main" \
      > "/etc/apt/sources.list.d/llvm-toolchain-${CLANG_TOOLS_VERSION}.list" && \
    /usr/local/libexec/vergil/llvm-apt-get update && \
    /usr/local/libexec/vergil/llvm-apt-get install -y --no-install-recommends \
      "clang-format-${CLANG_TOOLS_VERSION}" \
      "clang-tidy-${CLANG_TOOLS_VERSION}" \
      cppcheck \
      cmake \
      make \
      ninja-build \
      pkg-config && \
    update-alternatives --install /usr/bin/clang-format clang-format \
      "/usr/bin/clang-format-${CLANG_TOOLS_VERSION}" 100 && \
    update-alternatives --install /usr/bin/clang-tidy clang-tidy \
      "/usr/bin/clang-tidy-${CLANG_TOOLS_VERSION}" 100 && \
    update-alternatives --install /usr/bin/run-clang-tidy run-clang-tidy \
      "/usr/bin/run-clang-tidy-${CLANG_TOOLS_VERSION}" 100 && \
    rm -rf /var/lib/apt/lists/*

# Conan 2 (build/dependency manager) and gcovr (coverage) are Python tools; they
# float on their leading edge via uv, landing console scripts on the default
# PATH (see common/path-defaults.dockerfile).
#
# Their environments run on UV_TOOLS_PYTHON, never on the interpreter uv would
# find on its own. Since #970 the core Python (3.15) is a managed interpreter
# that /usr/local/bin/python3 links to, and uv finds it on PATH, so an install
# without --python resolves 3.15. lxml 6.2.1, which gcovr 8.8 needs, ships
# wheels only for cp38 to cp314: on 3.15 it builds from source and fails for
# lack of the libxml2 and libxslt headers (vergil-project/vergil-containers#1069).
# 3.14 is the newest minor every uv tool's dependencies have wheels for. uv
# fetches that interpreter into /opt/vergil/uv/tools-python, set for these
# installs alone, so the interpreter the environments run on does not depend on
# HOME (GitHub's container jobs set HOME=/github/home). The pin retires once lxml and every
# other C-extension dependency of conan and gcovr publish cp315 wheels; its
# docker/pins/pins.yml entry (uv-tools-python) is the tracking record.
ARG UV_TOOLS_PYTHON=3.14

RUN UV_PYTHON_INSTALL_DIR=/opt/vergil/uv/tools-python \
      uv tool install --no-config --python "${UV_TOOLS_PYTHON}" --managed-python conan && \
    UV_PYTHON_INSTALL_DIR=/opt/vergil/uv/tools-python \
      uv tool install --no-config --python "${UV_TOOLS_PYTHON}" --managed-python gcovr

# CONAN_HOME fixes Conan's home to a stable, HOME-independent path so the default
# profile baked in by each compiler image (via `conan profile detect`, issue #487)
# is found at runtime regardless of HOME. GitHub Actions forces HOME=/github/home
# in container jobs while local runs use /root (see common/path-defaults.dockerfile),
# so a profile under ~/.conan2 would be invisible in one context or the other;
# pinning CONAN_HOME makes `conan install` resolve the same baked profile in both.
ENV CONAN_HOME=/opt/conan2
