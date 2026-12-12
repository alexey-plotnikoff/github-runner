FROM ubuntu:24.04

ARG TARGETARCH
RUN echo "arch=$TARGETARCH"
# install curl
RUN apt update
RUN apt install -y curl libicu-dev jq openssh-client gettext-base libatomic1

# install docker
RUN apt-get update
RUN apt-get install ca-certificates curl
RUN install -m 0755 -d /etc/apt/keyrings
RUN curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
RUN chmod a+r /etc/apt/keyrings/docker.asc
RUN echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null
RUN apt-get update
RUN apt-get install -y docker-ce-cli

# install JDK
WORKDIR /opt
RUN apt-get install -y libavformat-dev libavdevice-dev python3-av
RUN if [ $TARGETARCH = "arm64" ]; then \
        curl -o graalvm-community.tar.gz -L https://github.com/graalvm/graalvm-ce-builds/releases/download/graal-25.6.5.1/graalvm-community-jdk-25i6-25.0.5.1_linux-aarch64_bin.tar.gz \
    ; fi
RUN if [ $TARGETARCH = "amd64" ]; then \
        curl -o graalvm-community.tar.gz -L https://github.com/graalvm/graalvm-ce-builds/releases/download/graal-25.6.5.1/graalvm-community-jdk-25i6-25.0.5.1_linux-x64_bin.tar.gz \
    ; fi
RUN tar -xzf graalvm-community.tar.gz
RUN rm -rf graalvm-community.tar.gz
RUN mv graalvm-community* jdk
ENV JAVA_HOME=/opt/jdk
ENV PATH=/opt/jdk/bin:$PATH
COPY intermediate.der /opt/jdk/
RUN keytool -importcert -alias home -keystore $JAVA_HOME/lib/security/cacerts -storepass changeit -file /opt/jdk/intermediate.der -noprompt
RUN rm -rf /opt/jdk/intermediate.der

# import Russian Trusted CA certificates of the Ministry of Digital Development (НУЦ Минцифры):
# root CA is the trust anchor, both issuing Sub CAs cover sites with incomplete chains
COPY certs/ /opt/jdk/certs/
RUN keytool -importcert -alias russian-trusted-root-ca -keystore $JAVA_HOME/lib/security/cacerts -storepass changeit -file /opt/jdk/certs/russian_trusted_root_ca.crt -noprompt && \
    keytool -importcert -alias russian-trusted-sub-ca -keystore $JAVA_HOME/lib/security/cacerts -storepass changeit -file /opt/jdk/certs/russian_trusted_sub_ca.crt -noprompt && \
    keytool -importcert -alias russian-trusted-sub-ca-2024 -keystore $JAVA_HOME/lib/security/cacerts -storepass changeit -file /opt/jdk/certs/russian_trusted_sub_ca_2024.crt -noprompt
RUN rm -rf /opt/jdk/certs

RUN apt-get clean && rm -rf /var/lib/apt/lists/*

WORKDIR /home/ubuntu
USER ubuntu

# install github runner
# ARG RUNNER_VERSION: empty (default) = latest release at build time;
# pin a version (docker build --build-arg RUNNER_VERSION=2.339.0) for reproducible builds.
# The SHA-256 digest is fetched from the GitHub release API and verified after download.
# Note: /bin/sh in this image is dash, whose echo builtin interprets backslash
# escapes and would corrupt the JSON \n sequences from the API, so printf is
# used instead. Raw control characters are stripped defensively before jq.
ARG RUNNER_VERSION=
RUN mkdir actions-runner
WORKDIR /home/ubuntu/actions-runner
RUN set -eu; \
    if [ -n "$RUNNER_VERSION" ]; then \
        RELEASE_JSON=$(curl -fsSL --retry 3 "https://api.github.com/repos/actions/runner/releases/tags/v${RUNNER_VERSION}"); \
    else \
        RELEASE_JSON=$(curl -fsSL --retry 3 "https://api.github.com/repos/actions/runner/releases/latest"); \
    fi; \
    RELEASE_JSON=$(printf '%s' "$RELEASE_JSON" | tr -d '\000-\037'); \
    if ! printf '%s' "$RELEASE_JSON" | jq -e 'type == "object" and (.tag_name | type == "string")' >/dev/null 2>&1; then \
        echo "ERROR: unexpected GitHub releases API response (rate limited or corrupted?), first 300 bytes:" >&2; \
        printf '%s' "$RELEASE_JSON" | head -c 300 >&2; \
        echo >&2; \
        exit 1; \
    fi; \
    RUNNER_VERSION=$(printf '%s' "$RELEASE_JSON" | jq -er '.tag_name | ltrimstr("v")'); \
    case "$TARGETARCH" in \
        amd64) RUNNER_PKG_ARCH=linux-x64 ;; \
        arm64) RUNNER_PKG_ARCH=linux-arm64 ;; \
        *) echo "Unsupported architecture: $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    RUNNER_TARBALL="actions-runner-${RUNNER_PKG_ARCH}-${RUNNER_VERSION}.tar.gz"; \
    RUNNER_SHA256=$(printf '%s' "$RELEASE_JSON" | jq -r --arg name "$RUNNER_TARBALL" '(first(.assets[] | select(.name == $name) | .digest) // empty) | sub("^sha256:"; "")'); \
    echo "Installing actions/runner ${RUNNER_VERSION} for ${RUNNER_PKG_ARCH} (sha256: ${RUNNER_SHA256:-unknown})"; \
    curl -fsSL --retry 3 -o "$RUNNER_TARBALL" "https://github.com/actions/runner/releases/download/v${RUNNER_VERSION}/${RUNNER_TARBALL}"; \
    if [ -n "$RUNNER_SHA256" ]; then \
        echo "${RUNNER_SHA256}  ${RUNNER_TARBALL}" | sha256sum -c -; \
    else \
        echo "WARNING: no digest published for ${RUNNER_TARBALL}, skipping checksum verification" >&2; \
    fi; \
    tar xzf "$RUNNER_TARBALL"; \
    rm -f "$RUNNER_TARBALL"
COPY actions-runner/add-runner.sh /home/ubuntu/actions-runner/add-runner.sh

# Download gradle
WORKDIR /home/ubuntu
COPY --chown=ubuntu gradle-template/ gradle-template/
WORKDIR /home/ubuntu/gradle-template
# RUN ./gradlew --version
RUN ./gradlew wrapper --gradle-version 9.9.3
RUN ./gradlew wrapper
# Install playwright
USER root
RUN cp -r /home/ubuntu/.gradle /root/.gradle
RUN ./gradlew playwright --args="install --with-deps"
RUN rm -rf /home/ubuntu/gradle-template
# Copy downloaded browsers to ubuntu user to avoid download twice
RUN cp -r /root/.cache /home/ubuntu/.cache
RUN chown -R ubuntu:ubuntu /home/ubuntu/.cache
USER ubuntu
# Set 1.44 by default for docker-java
RUN echo api.version=1.44 >> ~/.docker-java.properties


WORKDIR /home/ubuntu/actions-runner

CMD ["./add-runner.sh"]
