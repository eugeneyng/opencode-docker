FROM debian:bookworm-slim

# 1. Install base dependencies and language runtimes
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    ca-certificates \
    gh \
    git \
    golang-go \
    nodejs \
    npm \
    python3 \
    python3-pip \
    python3-venv \
    sudo \
    unzip \
    && rm -rf /var/lib/apt/lists/*

# 2. Install OpenCode and copy the binary to /usr/local/bin so all users can use it
#    (a symlink would not work: /root is not readable by the non-root user)
RUN curl -fsSL https://opencode.ai/v2/install | bash && \
    install -m 0755 "$(readlink -f /root/.opencode/bin/opencode)" /usr/local/bin/opencode && \
    rm -rf /root/.opencode && \
    opencode --version

# 3. Install Claude Code the same way; updates come from rebuilding the image
RUN curl -fsSL https://claude.ai/install.sh | bash && \
    install -m 0755 "$(readlink -f /root/.local/bin/claude)" /usr/local/bin/claude && \
    rm -rf /root/.local/bin/claude /root/.local/share/claude && \
    claude --version
ENV DISABLE_AUTOUPDATER=1

# 4. Create regular user with UID 1000, and grant limited sudo privileges for apt
RUN useradd -m -s /bin/bash -u 1000 opencode && \
    mkdir -p /etc/sudoers.d && \
    echo "opencode ALL=(ALL) NOPASSWD: /usr/bin/apt-get, /usr/bin/apt" > /etc/sudoers.d/opencode && \
    chmod 0440 /etc/sudoers.d/opencode

USER 1000:1000
WORKDIR /home/opencode

EXPOSE 4096

# Start Web UI for mobile client connections
CMD ["opencode", "serve", "--hostname", "0.0.0.0", "--port", "4096"]
