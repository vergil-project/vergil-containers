# --- d2 -----------------------------------------------------------------------
# D2, the text-to-diagram language and its renderer, for the diagrams the fleet
# draws (epic vergil-project/.github#2053, spec §7.3). The release archive names
# the architecture as TARGETARCH (linux-amd64 / linux-arm64), so no arch
# translation is needed. The project lives at terrastruct/d2, which redirects
# to d2lang/d2; the URL below names d2lang/d2 directly.
#
# D2_VERSION is a DELIBERATE REPRODUCIBILITY HOLD, not an auto-managed pin. The
# daily upstream refresh never floats it (resolve_latest.py does not list d2),
# so the fleet's rendered pictures change only when a human bumps the version
# here and its pins.yml entry together. The archive's SHA-256 digests move
# with the version and are pinned here, beside it.
#
# Before it is installed, the archive is verified against the per-architecture
# SHA-256 pinned here (D2_SHA256_AMD64 and _ARM64), never against a checksum
# downloaded beside it: sha256sum -c fails the build on any mismatch. The
# binary is extracted in a scratch directory that is removed after the install.
ARG TARGETARCH
ARG D2_VERSION=0.10.1
ARG D2_SHA256_AMD64=4a1660ec19c85ff359e7345524f4707bd9884fd891daeea656f5ff8640956403
ARG D2_SHA256_ARM64=028c6712ea58c40a909b448f1bbfa9fead88a07f16480bee3f6ed6db53ce2c8e

RUN case "${TARGETARCH}" in \
      amd64) D2_SHA256="${D2_SHA256_AMD64}" ;; \
      arm64) D2_SHA256="${D2_SHA256_ARM64}" ;; \
      *) echo "d2: unsupported TARGETARCH '${TARGETARCH}'" >&2; exit 1 ;; \
    esac && \
    : "${D2_SHA256:?d2: no pinned SHA-256 for this TARGETARCH}" && \
    D2_DIR="$(mktemp -d)" && \
    D2_ARCHIVE="${D2_DIR}/d2.tar.gz" && \
    curl -fsSL --retry 5 --retry-all-errors --retry-delay 2 \
      "https://github.com/d2lang/d2/releases/download/v${D2_VERSION}/d2-v${D2_VERSION}-linux-${TARGETARCH}.tar.gz" \
      -o "${D2_ARCHIVE}" && \
    echo "${D2_SHA256}  ${D2_ARCHIVE}" | sha256sum -c - && \
    tar -xzf "${D2_ARCHIVE}" -C "${D2_DIR}" && \
    install -m 0755 "${D2_DIR}/d2-v${D2_VERSION}/bin/d2" /usr/local/bin/d2 && \
    rm -rf "${D2_DIR}"
