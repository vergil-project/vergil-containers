# --- OpenTofu -----------------------------------------------------------------
# Pinned OpenTofu release binary for in-sandbox `tofu fmt -check` and
# `tofu init -backend=false && tofu validate` (syntax + type checking, no cloud
# credentials). OpenTofu's release artifacts name the architecture exactly as
# TARGETARCH (linux_amd64 / linux_arm64), so no arch translation is needed.
# OPENTOFU_VERSION is auto-managed (docker/pins/pins.yml): the daily upstream
# refresh floats it.
#
# Before extraction the tarball is verified against the per-architecture
# SHA-256 pinned here (OPENTOFU_SHA256_AMD64 and _ARM64;
# vergil-containers#945), never against a checksum downloaded beside it:
# sha256sum -c fails the build on any mismatch. The daily upstream refresh
# writes both digests from the tarball's line in the release's
# tofu_<version>_SHA256SUMS in the same run that floats the version
# (resolve_latest.py, TOOL_DIGESTS), so every digest change shows in its
# refresh PR.
ARG TARGETARCH
ARG OPENTOFU_VERSION=1.13.11
ARG OPENTOFU_SHA256_AMD64=a1a6709a90d0e83a8ad8108df9a1aeec7e9d33127670e5a4ccbe244125a79e44
ARG OPENTOFU_SHA256_ARM64=f161e2190a1b1c743748bc73acb2a0d9f139e01334d10fbf5213ced0cf7484aa

RUN case "${TARGETARCH}" in \
      amd64) TOFU_SHA256="${OPENTOFU_SHA256_AMD64}" ;; \
      arm64) TOFU_SHA256="${OPENTOFU_SHA256_ARM64}" ;; \
      *) echo "opentofu: unsupported TARGETARCH '${TARGETARCH}'" >&2; exit 1 ;; \
    esac && \
    : "${TOFU_SHA256:?opentofu: no pinned SHA-256 for this TARGETARCH}" && \
    TOFU_TARBALL="tofu_${OPENTOFU_VERSION}_linux_${TARGETARCH}.tar.gz" && \
    curl -fsSL --retry 5 --retry-all-errors --retry-delay 2 \
      "https://github.com/opentofu/opentofu/releases/download/v${OPENTOFU_VERSION}/${TOFU_TARBALL}" \
      -o "/tmp/${TOFU_TARBALL}" && \
    echo "${TOFU_SHA256}  /tmp/${TOFU_TARBALL}" | sha256sum -c - && \
    tar -xzf "/tmp/${TOFU_TARBALL}" -C /usr/local/bin/ tofu && \
    rm "/tmp/${TOFU_TARBALL}"
