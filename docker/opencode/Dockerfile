FROM node:20-bookworm

ARG OPENCODE_VERSION=1.17.6

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        git \
        openjdk-17-jdk-headless \
        python3 \
        python3-pip \
        python3-venv \
        ripgrep \
    && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL https://opencode.ai/install | bash -s -- --version "${OPENCODE_VERSION}"
RUN cp /root/.opencode/bin/opencode /usr/local/bin/opencode \
    && chmod 0755 /usr/local/bin/opencode

RUN groupadd --gid 10001 opencode \
    && useradd --uid 10001 --gid 10001 --create-home opencode \
    && mkdir -p /workspace \
    && chown -R opencode:opencode /workspace /home/opencode

ENV PATH="/usr/local/bin:/home/opencode/.opencode/bin:${PATH}"
ENV HOME="/home/opencode"

USER opencode
WORKDIR /workspace

ENTRYPOINT ["opencode"]
