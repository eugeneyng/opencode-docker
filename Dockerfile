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

# 2. Install OpenCode and symlink to /usr/local/bin so all users can use it)
RUN curl -fsSL https://opencode.ai/v2/install | bash
RUN ln -sf /root/.opencode/bin/opencode /usr/local/bin/opencode && \
    ls -la /usr/local/bin/opencode

# 3. Create regular user with UID 1000, and grant limited sudo privileges for apt
RUN useradd -m -s /bin/bash -u 1000 opencode && \
    mkdir -p /etc/sudoers.d && \
    echo "opencode ALL=(ALL) NOPASSWD: /usr/bin/apt-get, /usr/bin/apt" > /etc/sudoers.d/opencode && \
    chmod 0440 /etc/sudoers.d/opencode

USER 1000:1000
WORKDIR /home/opencode

EXPOSE 4096

# Start Web UI for mobile client connections
CMD ["opencode", "serve", "--hostname", "0.0.0.0", "--port", "4096"]
