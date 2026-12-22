# opencode-docker

A minimal [OpenCode](https://opencode.ai) container that serves the Web UI so you can connect from a browser or the mobile client. It is designed to run behind a reverse proxy (e.g. Nginx Proxy Manager) rather than exposing its port directly. It bundles common language runtimes (Go, Node.js, Python) and runs as a non-root user. Prebuilt images are published to GHCR and Docker Hub (see [Images](#images)).

## Requirements

- Docker with the Compose plugin (`docker compose`)
- A Docker network shared with your reverse proxy

Create the network once if it does not already exist:

```
docker network create default
```

## Images

Prebuilt multi-arch (`linux/amd64`, `linux/arm64`) images are published to both registries on every push to `main`, on `v*` tags, and weekly:

| Registry   | Image                               |
| ---------- | ----------------------------------- |
| GHCR       | `ghcr.io/eugeneyng/opencode-docker` |
| Docker Hub | `squeegene/opencode-docker`         |

Tags:

| Tag               | When                                               |
| ----------------- | -------------------------------------------------- |
| `latest`          | Pushes to `main` (and manual or scheduled runs)    |
| `main`            | Pushes to `main`                                   |
| `sha-<short-sha>` | Every build, pinned to a commit                    |
| `X.Y.Z`, `X.Y`    | When you push a `vX.Y.Z` git tag                   |

To update an existing deployment:

```bash
docker compose pull && docker compose up -d
```

## Configuration

Environment variables are set in `compose.yml`:

| Variable                   | Description                             | Default    |
| -------------------------- | --------------------------------------- | ---------- |
| `GH_TOKEN`                 | Token for the GitHub CLI (`gh`)         | –          |
| `OPENCODE_SERVER_PASSWORD` | Password for the Web UI / API           | `opencode` |
| `OPENCODE_SERVER_USERNAME` | Username for the Web UI / API           | `opencode` |
| `OPENROUTER_API_KEY`       | Optional OpenRouter API key (commented) | –          |

Values are read from your shell environment or a `.env` file placed next to `compose.yml` (Compose loads it automatically), so secrets need not be committed.

**Change the default credentials before exposing the service.**

## Usage

Pull the published image and start the container:

```bash
docker compose pull
docker compose up -d
```

### Building locally

To build from the local `Dockerfile` instead of pulling, replace the `image:` line in `compose.yml` with `build: .` (the file contains a comment showing the swap), then:

```bash
docker compose up -d --build
```

The server listens on port `4096` inside the container. It intentionally does **not** publish that port to the host — the service is meant to sit behind a reverse proxy such as [Nginx Proxy Manager](https://nginxproxymanager.com), so keep the `ports` section in `compose.yml` commented out.

### Reverse proxy

1. Put the proxy container on the same `default` network as this container.
2. Create a Proxy Host pointing at this container:
   - **Forward Hostname / IP:** `opencode-docker`
   - **Forward Port:** `4096`
   - **Scheme:** `http`
3. Enable **Websockets Support**, then attach your domain and SSL certificate
   as usual in the proxy's UI.

Because the proxy and OpenCode share the `default` network, the container name resolves directly and no host port needs to be exposed. Log in to the Web UI with the username and password from the environment above.

Stop the container:

```
docker compose down
```

## Volumes

| Host path    | Container path    | Purpose                                   |
| ------------ | ----------------- | ----------------------------------------- |
| `./data`     | `/home/opencode`   | OpenCode config, auth, and session state  |
| `./workspace`| `/workspace`       | Your projects, accessible to OpenCode     |

Both directories are created on first run if missing.

## Notes

- The container runs as user `opencode` (UID `1000`), matching the default Docker host user. If your host UID differs, adjust the `useradd -u` value in the `Dockerfile`.
- The `opencode` user has passwordless `sudo` for `apt`/`apt-get` only, so you can install packages with `docker compose exec opencode sudo apt-get install ...`.
- The healthcheck polls `http://127.0.0.1:4096/global/health`.
- The GitHub CLI (`gh`) is preinstalled and authenticates from `GH_TOKEN`; its config persists in `./data/.config/gh`.
- [Claude Code](https://code.claude.com/docs) (`claude`) is preinstalled. Run `docker compose exec opencode claude` once to log in; its login and settings persist in `./data`. Its auto-updater is disabled, so updates come from the image.
- To update OpenCode and Claude Code, pull the latest image:
  `docker compose pull && docker compose up -d`. Images are rebuilt on every push to `main` and weekly. The weekly build skips the build cache, so it always picks up the current releases; other builds may reuse cached versions. To rebuild locally, switch `compose.yml` to `build: .` and run `docker compose build --no-cache`.
- Images are published by `.github/workflows/docker-publish.yml`, which authenticates to GHCR with the built-in `GITHUB_TOKEN` and to Docker Hub with a `DOCKERHUB_USERNAME` repository variable plus a `DOCKERHUB_TOKEN` secret.
