# sshd and the tools to look at and fix files over ssh. Only the tools: the configuration (sshd_config,
# the login shell, passwd and group, the host key and the authorized keys) is given by whoever runs the image.
FROM ubuntu:26.04@sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd

LABEL org.opencontainers.image.source=https://github.com/yuanying/natsumi-sshd

# --no-install-recommends keeps out what sshd and the tools only suggest (xauth, ssh-import-id, ...);
# what is wanted is listed by name. C.UTF-8 is part of glibc, so no locales package is needed.
# CVE-2026-136270: explicitly refresh the glibc family; fail closed below the fixed version.
RUN apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        libc-bin \
        libc-gconv-modules-extra \
        libc6 \
        login.defs \
        passwd \
        openssh-server \
        openssh-client \
        ca-certificates \
        curl \
        vim \
        git \
        less \
        jq \
        ripgrep \
        rsync \
        procps \
        bash && \
    glibc_version="$(dpkg-query -W -f='${Version}' libc6)" && \
    dpkg --compare-versions "$glibc_version" ge 2.43-2ubuntu2.8 && \
    for package in libc-bin libc-gconv-modules-extra libc6; do \
        test "$(dpkg-query -W -f='${Status}' "$package")" = 'install ok installed' && \
        test "$(dpkg-query -W -f='${Version}' "$package")" = "$glibc_version" || exit 1; \
    done && \
    for package in login.defs passwd; do \
        test "$(dpkg-query -W -f='${Status}' "$package")" = 'install ok installed' && \
        dpkg --compare-versions "$(dpkg-query -W -f='${Version}' "$package")" ge '1:4.17.4-2ubuntu3.2' || exit 1; \
    done && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/* && \
    # The package makes host keys at install time; a public image must not carry them.
    rm -f /etc/ssh/ssh_host_*

EXPOSE 22

# Nothing runs before sshd. Without a host key given in a configuration, this default does not start.
CMD ["/usr/sbin/sshd", "-D", "-e"]
