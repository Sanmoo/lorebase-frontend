# Development environment the Software Factory builds for the Works of this repository (not a production image). It meets the
# Environment contract of the Factory, carries what the gate (make check) needs so the Builder only runs flutter pub get, and
# carries what a visual evidence capture needs: Node and the Chromium headless shell (#27).
#
# Two stages. Flutter publishes no Linux arm64 SDK archive, so the Flutter SDK still comes from the pinned multi-arch Flutter
# image, but that image is only the SDK's source: the final stage is a clean Ubuntu 24.04, and the base image's Android SDK
# (1.3 GB), its Java and its mise never reach the image. That is what pays for Node and the browser inside the 7.8 GB disk the
# lambda gives the guest, where the image bytes ARE the disk and there is no second volume (#18, #27).
#
# Browser and Playwright move together: PLAYWRIGHT_VERSION below must equal the Playwright version locked in e2e/package-lock.json,
# and test/factory/playwright_version_test.dart fails `make check` when the two diverge. Change both in the same commit, then run
# `make e2e-browser-smoke`, which opens the browser and writes a PNG; e2e/README.md repeats this where the e2e lives.
ARG FLUTTER_BASE_IMAGE=ghcr.io/cirruslabs/flutter:3.41.8@sha256:b74d303015358724aeaadc3d67420acaf5e1263d0225d04887e86e6f63c2c3bc
ARG NODE_VERSION=24.21.0
ARG PLAYWRIGHT_VERSION=1.62.1

# --- The Flutter SDK, pruned, split into layers ----------------------------------------------------------------
# Only bin/ (with bin/cache) and packages/ of the SDK are used by the gate and by a web build, so the Android and iOS engine
# artifacts (758 MB), dev/, engine/, examples/ and docs/ are deleted before anything is copied. This stage is never the final image.
FROM ${FLUTTER_BASE_IMAGE} AS flutter-raw

RUN set -eux; \
    rm -rf /sdks/flutter/bin/cache/artifacts/engine/android-*; \
    rm -rf /sdks/flutter/bin/cache/artifacts/engine/ios*; \
    rm -rf /sdks/flutter/dev /sdks/flutter/engine /sdks/flutter/examples /sdks/flutter/docs \
           /sdks/flutter/buildtools /sdks/flutter/third_party

# #18: the lambda adapter fails to write a big layer, and it failed exactly on the layer that carried the whole SDK. The SDK
# therefore never travels as one: each of its three big trees is taken straight from the untouched base image, in a COPY of its own,
# and the two stages below exist only to hold the deletions that make those COPYs add up to the whole SDK without copying anything
# twice. What is left of the SDK travels in the last COPY, which is also what keeps a file a future Flutter image adds.
FROM flutter-raw AS flutter-sdk-without-snapshots
RUN rm -rf /sdks/flutter/bin/cache/dart-sdk/bin/snapshots

FROM flutter-raw AS flutter-sdk-rest
RUN rm -rf /sdks/flutter/bin/cache/dart-sdk /sdks/flutter/packages

# --- Final image ----------------------------------------------------------------------------------------------
FROM ubuntu:24.04@sha256:168a88cc61bdd95c8f871e3903d4e0a525e340c2b28a70dadd6d1503ecc7c391

# The versions at the top are global build args: a stage that uses one of them re-declares it (no default here, so it keeps
# the value declared above and stays a single place to change).
ARG NODE_VERSION
ARG PLAYWRIGHT_VERSION

# The Environment contract: gh, the docker CLI and daemon and sshd are what the base lacks, and make is the entry point of this
# repository (make check). curl, unzip and xz-utils are what the Flutter tool calls to unpack the artifacts it still downloads on
# first use (the web SDK is not baked in, as before); clang, cmake and ninja, which the Flutter image had, the gate never used.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      bash ca-certificates curl docker.io gh git make openssh-server python3 unzip xz-utils \
 && rm -rf /var/lib/apt/lists/*

# What the Chromium headless shell links against — its deb.deps, reduced to the libraries its own ldd reports — plus one font: the
# Ubuntu base carries none, and a screenshot without a font shows boxes where the text should be.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      fonts-dejavu-core libasound2t64 libatk-bridge2.0-0t64 libatk1.0-0t64 libatspi2.0-0t64 libdbus-1-3 libexpat1 libgbm1 \
      libglib2.0-0t64 libnspr4 libnss3 libudev1 libvulkan1 libx11-6 libxcb1 libxcomposite1 libxdamage1 libxext6 libxfixes3 \
      libxkbcommon0 libxrandr2 \
 && rm -rf /var/lib/apt/lists/*

# Node, from the official tarball, pinned and checked by SHA-256, exactly as the factory's own Dockerfile does. dpkg knows the
# architecture the build runs on, so nothing is guessed. node, npm and npx land in /usr/local/bin, which is in the fixed PATH of
# every Builder command; no node_modules and no npm cache are left behind (npm ci stays a step of whoever runs the e2e).
RUN set -eux; \
    case "$(dpkg --print-architecture)" in \
      amd64) node_arch=x64;   node_sha256=fd8e59d5a511510f6a298afb548f18c7d2b1be404d8b4a27d94fbe49f56cb2d6 ;; \
      arm64) node_arch=arm64; node_sha256=6ad1325edbdb5649c379b75a237147a666c95d4f9ae8d340fef2d1575d289ad2 ;; \
      *) echo "no pinned Node tarball for $(dpkg --print-architecture)" >&2; exit 1 ;; \
    esac; \
    tarball="node-v${NODE_VERSION}-linux-${node_arch}.tar.xz"; \
    curl -fsSLO --max-time 600 "https://nodejs.org/dist/v${NODE_VERSION}/${tarball}"; \
    echo "${node_sha256}  ${tarball}" | sha256sum -c -; \
    tar -xJf "${tarball}" -C /usr/local --strip-components=1 --no-same-owner; \
    rm "${tarball}"; \
    node --version

# The Chromium headless shell in the exact revision of the Playwright pinned in e2e/package-lock.json. Only the shell is installed:
# 340 MB against the 641 MB of the full Chromium that filled the disk in #15, and a headless screenshot is all this Environment is
# asked for. PLAYWRIGHT_BROWSERS_PATH exists during the build only: the Factory runs every command with a nearly empty environment,
# so the directory Playwright derives from $HOME is what finds the browser at run time (the links below are that, not a variable).
ENV PLAYWRIGHT_BROWSERS_PATH=/opt/ms-playwright
RUN set -eux; \
    npx --yes "playwright@${PLAYWRIGHT_VERSION}" install --only-shell chromium; \
    npm cache clean --force; \
    rm -rf /root/.npm

# Read and execute for everyone, write for no one: the Builder's uid is picked when the MicroVM boots (from 1000 up) and cannot be
# known here, so chown is not an option. Read-only /opt is also what makes `make e2e-install` inside the factory fail loudly on the
# write instead of downloading the full Chromium onto the disk again (#27).
RUN chmod -R a+rX /opt/ms-playwright

# The factory runs every command with HOME pointing at the workspace and with an almost empty environment, so Playwright's default
# registry directory ($HOME/.cache/ms-playwright) is what has to resolve. These links cover the two shapes of HOME in use: a home/
# inside the workspace, which is what the Sandbox uses today, and the workspace itself.
RUN set -eux; \
    mkdir -p /workspace/home/.cache /workspace/.cache /home/builder/.cache /root/.cache; \
    ln -sfn /opt/ms-playwright /workspace/home/.cache/ms-playwright; \
    ln -sfn /opt/ms-playwright /workspace/.cache/ms-playwright; \
    ln -sfn /opt/ms-playwright /home/builder/.cache/ms-playwright; \
    ln -sfn /opt/ms-playwright /root/.cache/ms-playwright

# The Flutter SDK in four layers, none of them close to the size that broke the lambda build (#18). Every tree here appears in
# exactly one COPY: dart-sdk/bin/snapshots (343 MB), the rest of dart-sdk (268 MB) and packages (76 MB) taken one by one, plus what
# the stages above left in /sdks/flutter (~195 MB).
COPY --from=flutter-raw /sdks/flutter/bin/cache/dart-sdk/bin/snapshots /sdks/flutter/bin/cache/dart-sdk/bin/snapshots
COPY --from=flutter-sdk-without-snapshots /sdks/flutter/bin/cache/dart-sdk /sdks/flutter/bin/cache/dart-sdk
COPY --from=flutter-raw /sdks/flutter/packages /sdks/flutter/packages
COPY --from=flutter-sdk-rest /sdks/flutter /sdks/flutter

# The Factory gives every command a fixed PATH, so flutter and dart are linked into /usr/local/bin (both scripts follow the link).
# Commands run as the non-root builder: the SDK rewrites its stamps and lock in bin/cache, writes flutter_tools/.dart_tool and runs
# git in its own root-owned tree. Write access goes only there and to the directories, because a chmod -R over the whole SDK copies
# all of it into a new layer, which is the layer the lambda adapter failed to write (#18).
RUN ln -s /sdks/flutter/bin/flutter /sdks/flutter/bin/dart /usr/local/bin/ \
 && find /sdks/flutter -type d -exec chmod a+rwx {} + \
 && find /sdks/flutter/bin/cache -maxdepth 1 -type f -exec chmod a+rw {} + \
 && chmod -R a+rw /sdks/flutter/packages/flutter_tools/.dart_tool \
 && git config --system --add safe.directory /sdks/flutter
