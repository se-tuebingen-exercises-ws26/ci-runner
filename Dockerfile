# Builder image with sbt 2 + Scala 3.9 pre-installed and caches pre-warmed.
# Projects bring their own build.sbt; this image only provides the toolchain.
# The sbt and Scala versions (and any extra pre-fetched dependencies) are
# defined by the warmup/ project, not here.
#
# The base image comes from flake.nix (`nix build` + `docker load`); in CI it is
# passed in as the named build context "nix-base".

# ---------- Stage 1: fetch and trim the sbt runner ----------
FROM nix-base AS sbt-dist

# Version of the sbt runner script; it launches whatever sbt.version a project pins
ARG SBT_RUNNER_VERSION=2.0.9

ADD https://github.com/sbt/sbt/releases/download/v${SBT_RUNNER_VERSION}/sbt-${SBT_RUNNER_VERSION}.tgz /tmp/sbt.tgz
RUN mkdir -p /opt \
 # (the Nix base image has no /opt, unlike Debian/Ubuntu-based images)
 && tar -xzf /tmp/sbt.tgz -C /opt \
 # The tarball ships sbtn native clients for every OS/arch (~165 MB). Keep only
 # the one for this platform (for `sbt --client`); drop the Windows script too.
 && find /opt/sbt/bin \( -name 'sbtn-*' ! -name "sbtn-$(uname -m)-pc-linux" \) -o -name 'sbt.bat' | xargs rm -f \
 # sbt 2 defaults to the native thin client (sbtn), which spawns a background
 # server and fails in non-interactive builds. Run sbt directly in the JVM instead.
 && echo "--server" >> /opt/sbt/conf/sbtopts \
 # Keep sbt's boot dir, ivy home and caches in a fixed location, so they work
 # (and stay pre-warmed) no matter which user or $HOME the container runs with.
 && echo "-Duser.home=/opt/sbt-home" >> /opt/sbt/conf/sbtopts

# ---------- Stage 2: the actual image ----------
FROM nix-base

# Only the trimmed runner is copied; the tarball never enters this image
COPY --from=sbt-dist /opt/sbt /opt/sbt
ENV PATH="/opt/sbt/bin:${PATH}" \
    COURSIER_CACHE=/opt/sbt-home/.cache/coursier

# Pre-warm: compile the warmup project (main + test) so sbt, the Scala compiler,
# compiler bridge and all its dependencies land in the caches, then delete it.
COPY warmup /tmp/warmup
RUN mkdir -p /opt/sbt-home \
 && cd /tmp/warmup \
 && sbt -batch Test/compile \
 && sbt -batch scalafmtAll \
 && cd / && rm -rf /tmp/warmup \
 # Any uid must be able to take lock files and add to the caches
 && chmod -R a+rwX /opt/sbt-home \
 && mkdir -p /workspace && chmod a+rwx /workspace

# Pre-warm old versions: compile the warmup project (main + test) so sbt, the Scala compiler,
# compiler bridge and all its dependencies land in the caches, then delete it.
COPY warmup_old /tmp/warmup_old
RUN mkdir -p /opt/sbt-home \
 && cd /tmp/warmup_old \
 && sbt -batch Test/compile \
 && sbt -batch scalafmtAll \
  && sbt -batch scalafmtCheck \
 && cd / && rm -rf /tmp/warmup_old \
 # Any uid must be able to take lock files and add to the caches
 && chmod -R a+rwX /opt/sbt-home \
 && mkdir -p /workspace && chmod a+rwx /workspace

# Pre-warm card game
COPY card-game-template /tmp/warmup_cg
RUN mkdir -p /opt/sbt-home \
 && cd /tmp/warmup_cg \
 && sbt -batch Test/compile \
 && cd / && rm -rf /tmp/warmup_cg \
 # Any uid must be able to take lock files and add to the caches
 && chmod -R a+rwX /opt/sbt-home \
 && mkdir -p /workspace && chmod a+rwx /workspace

# Pre-warm stainless
COPY abs /tmp/warmup_abs
RUN mkdir -p /opt/sbt-home \
 && cd /tmp/warmup_abs \
 && sbt -batch Test/compile \
 && sbt -batch scalafmtAll \
  && sbt -batch scalafmtCheck \
 && cd / && rm -rf /tmp/warmup_abs \
 # Any uid must be able to take lock files and add to the caches
 && chmod -R a+rwX /opt/sbt-home \
 && mkdir -p /workspace && chmod a+rwx /workspace

WORKDIR /workspace
CMD ["sbt"]
