# Development environment the Software Factory builds for the Works of this repository (not a production image). It meets the
# Environment contract of the Factory and carries what the gate (make check) needs, so the Builder only runs flutter pub get.
# Flutter publishes no Linux arm64 SDK archive, so the base is the multi-arch Flutter 3.41.8 image (mise.toml) that the old
# environment already pinned, by its index digest (amd64 and arm64). It is Ubuntu 24.04 with Java 21 (mise.toml) and the Android SDK.
FROM ghcr.io/cirruslabs/flutter:3.41.8@sha256:b74d303015358724aeaadc3d67420acaf5e1263d0225d04887e86e6f63c2c3bc

# The Environment contract: gh, the docker CLI and daemon and sshd are what the base lacks.
RUN apt-get update \
 && apt-get install -y --no-install-recommends bash ca-certificates docker.io gh git openssh-server python3 \
 && rm -rf /var/lib/apt/lists/*

# The Factory gives every command a fixed PATH, so flutter and dart are linked into /usr/local/bin (both scripts follow the link).
# Commands run as the non-root builder: the SDK writes its cache and lock under bin/cache and runs git in its own root-owned tree.
RUN ln -s /sdks/flutter/bin/flutter /sdks/flutter/bin/dart /usr/local/bin/ \
 && chmod -R a+rwX /sdks/flutter \
 && git config --system --add safe.directory /sdks/flutter
