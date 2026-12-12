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
RUN mkdir actions-runner
WORKDIR /home/ubuntu/actions-runner
RUN if [ $TARGETARCH = "arm64" ]; then \
        curl -o actions-runner-osx-arm64-2.338.2.tar.gz -L https://github.com/actions/runner/releases/download/v2.338.2/actions-runner-osx-arm64-2.338.2.tar.gz && \
        echo "25a065af409ffa317ab4d5a3b614dd15fc9c40f2172bc1b35a1b1258e919a388 actions-runner-osx-arm64-2.338.2.tar.gz" | sha256sum -c && \
        tar xzf ./actions-runner-osx-arm64-2.338.2.tar.gz && \
        rm -rf actions-runner-osx-arm64-2.338.2.tar.gz \
    ; fi
RUN if [ $TARGETARCH = "amd64" ]; then \
        curl -o actions-runner-linux-x64-2.338.2.tar.gz -L https://github.com/actions/runner/releases/download/v2.338.2/actions-runner-linux-x64-2.338.2.tar.gz && \
        echo "baebf204307bac6193480852732f0aba2ae97b6c5597c244f4d5558390147c40 actions-runner-linux-x64-2.338.2.tar.gz" | sha256sum -c && \
        tar xzf ./actions-runner-linux-x64-2.338.2.tar.gz && \
        rm -rf actions-runner-linux-x64-2.338.2.tar.gz \
    ; fi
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
