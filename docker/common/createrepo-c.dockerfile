# --- createrepo_c ------------------------------------------------------------
# The distro's createrepo_c, which builds the dnf repository metadata of the
# package index: build-index in vergil-actions' publish-index.yml (epic
# vergil-project/.github#1934, spec §3 goal 1). It sits beside rpm
# (common/rpm.dockerfile), which the same index work reads .rpm packages with.
#
# Unpinned by design, like rpm and pandoc: apt floats it cleanly by dropping
# the version, so it stays out of the docker/pins/ mechanism-pin set. See
# docker/pins/pins.yml.
#
# The image's own smoke check runs at build time: `createrepo_c --version`
# runs, or the build fails loud.
RUN apt-get update && \
    apt-get install -y --no-install-recommends createrepo-c && \
    rm -rf /var/lib/apt/lists/* && \
    createrepo_c --version
