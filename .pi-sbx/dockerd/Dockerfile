# Ambiente do pi-sbx para os perfis dockerd (adapter docker-dind), daytona e lambda (adapter lambda-microvm): o do .factory/Dockerfile
# (Flutter 3.41.8 de mise.toml, Java 21, Android SDK, Ubuntu 24.04) mais o Contract do pi-sbx (bash, git, tar, find, grep, dockerd;
# python3 para o lambda-microvm) e as ferramentas do agente. No lambda ninguém inicia o dockerd: /t fica um diretório comum.
# O daytona só roda linux/amd64; a imagem base é multi-arch, fixada pelo digest do índice.
# No daytona, / é overlayfs e o Sandbox.remove recusa árvores nele: o TMPDIR é /t, bind mount do ext4 de /var/lib/docker, curto
# (SANDBOX_RUNTIME_PATH_TOO_LONG) e canônico (symlink falha com SESSION_ROOT_NOT_CANONICAL); dockerd-with-tmp o refaz a cada boot.
FROM ghcr.io/cirruslabs/flutter:3.41.8@sha256:b74d303015358724aeaadc3d67420acaf5e1263d0225d04887e86e6f63c2c3bc
ARG RTK_VERSION=0.51.0
RUN apt-get update \
 && apt-get install -y --no-install-recommends bash ca-certificates curl docker.io fd-find gh git make python3 ripgrep \
 && rm -rf /var/lib/apt/lists/* \
 && ln -s /usr/bin/fdfind /usr/local/bin/fd
# PATH fixo: flutter e dart ligados em /usr/local/bin; o SDK grava cache e lock em bin/cache e roda git na própria árvore.
RUN ln -s /sdks/flutter/bin/flutter /sdks/flutter/bin/dart /usr/local/bin/ \
 && chmod -R a+rwX /sdks/flutter \
 && git config --system --add safe.directory /sdks/flutter
COPY dockerd-with-tmp /usr/bin/dockerd-with-tmp
RUN mkdir /t \
 && mv /usr/bin/dockerd /usr/bin/dockerd.real \
 && mv /usr/bin/dockerd-with-tmp /usr/bin/dockerd \
 && chmod 755 /usr/bin/dockerd
ENV TMPDIR=/t
# rtk: o pi-rtk-optimizer reescreve comandos para `rtk ...`.
RUN case "$(uname -m)" in \
      x86_64) t=x86_64-unknown-linux-musl ;; \
      aarch64) t=aarch64-unknown-linux-gnu ;; \
      *) echo "rtk: unsupported arch $(uname -m)" >&2; exit 1 ;; \
    esac \
 && curl -fsSL "https://github.com/rtk-ai/rtk/releases/download/v${RTK_VERSION}/rtk-$t.tar.gz" | tar -xz -C /usr/local/bin rtk
