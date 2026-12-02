# --- shfmt ----------------------------------------------------------------------
# Pinned shfmt release binary (mvdan/sh), the shell script formatter. Its
# release binaries name the architecture exactly as TARGETARCH
# (shfmt_v<version>_linux_amd64 / _arm64), so no arch translation is needed.
# SHFMT_VERSION is auto-managed (docker/pins/pins.yml): the daily upstream
# refresh floats it.
#
# Before it is installed, the binary is verified against the per-architecture
# SHA-256 pinned here (SHFMT_SHA256_AMD64 and _ARM64; vergil-containers#994):
# sha256sum -c fails the build on any mismatch. Upstream publishes no
# checksums, so the daily upstream refresh downloads each binary and writes
# its SHA-256 in the same run that floats the version (resolve_latest.py,
# TOOL_DIGESTS, the `asset` layout). That is trust on first sight at refresh
# time: every digest change shows in its refresh PR, and any later change to a
# pinned binary fails the build. This fragment pins shfmt alone, so the
# refresh's path fence ties the digests to this tool's version.
ARG TARGETARCH
ARG SHFMT_VERSION=3.15.0
ARG SHFMT_SHA256_AMD64=f2492d84c0608cccadabf7b1f94f0b669352f17c5d19ecac5f1418b6835f5e41
ARG SHFMT_SHA256_ARM64=80d76b688845a088c186a33842ab92678de473535e8c4a52a8777d0c69bd435a

RUN case "${TARGETARCH}" in \
      amd64) SHFMT_SHA256="${SHFMT_SHA256_AMD64}" ;; \
      arm64) SHFMT_SHA256="${SHFMT_SHA256_ARM64}" ;; \
      *) echo "shfmt: unsupported TARGETARCH '${TARGETARCH}'" >&2; exit 1 ;; \
    esac && \
    : "${SHFMT_SHA256:?shfmt: no pinned SHA-256 for this TARGETARCH}" && \
    SHFMT_BIN="shfmt_v${SHFMT_VERSION}_linux_${TARGETARCH}" && \
    curl -fsSL --retry 5 --retry-all-errors --retry-delay 2 \
      "https://github.com/mvdan/sh/releases/download/v${SHFMT_VERSION}/${SHFMT_BIN}" \
      -o "/tmp/${SHFMT_BIN}" && \
    echo "${SHFMT_SHA256}  /tmp/${SHFMT_BIN}" | sha256sum -c - && \
    install -m 0755 "/tmp/${SHFMT_BIN}" /usr/local/bin/shfmt && \
    rm "/tmp/${SHFMT_BIN}" && \
    shfmt --version
