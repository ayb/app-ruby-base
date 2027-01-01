# app-ruby-base

Shared Debian slim base Docker images for Rails applications with pre-installed Bundler, native gem build toolchains (`builder`), and lean production runtime libraries (`runtime`) including YJIT and jemalloc.

Built for multiple Ruby versions from a single parameterized `Dockerfile` and [`versions.json`](./versions.json) so apps can migrate independently toward Ruby 4.1.

## Usage

```dockerfile
ARG RUBY_BUILDER_IMAGE=ghcr.io/ayb/app-ruby-base:3.3.14-slim-builder
ARG RUBY_RUNTIME_IMAGE=ghcr.io/ayb/app-ruby-base:3.3.14-slim

FROM ${RUBY_BUILDER_IMAGE} AS builder
WORKDIR /app
# ... bundle install, bootsnap precompile, assets:precompile ...

FROM ${RUBY_RUNTIME_IMAGE}
WORKDIR /app
# ... copy gems and application code, create non-root user, CMD ...
```

### What's included

- **`builder` (`*-slim-builder`)**:
  - Official `ruby:<version>-slim` + pinned Bundler
  - `build-essential`, `git`, `pkg-config`, `curl`, `ca-certificates`
  - Native gem headers: `libpq-dev`, `libyaml-dev`, `libxml2-dev`, `libxslt1-dev`, `libffi-dev`
  - `shared-mime-info`, `tzdata`
- **`runtime` (`*-slim`)**:
  - Official `ruby:<version>-slim` + pinned Bundler
  - Runtime libraries & tools: `postgresql-client`, `libpq5`, `libjemalloc2`, `libvips`, `imagemagick`, `libcurl4`, `curl`, `file`, `bash`, `ca-certificates`, `shared-mime-info`, `tzdata`
  - Symlinks at `/usr/local/lib/libjemalloc.so.2` and `/usr/local/lib/libjemalloc.so`
  - `RUBY_YJIT_ENABLE=1` and `LD_PRELOAD="/usr/local/lib/libjemalloc.so.2"` enabled by default (override in your app Dockerfile or `Procfile` as needed)

> **App-specific heavy packages** (e.g., video/3D rendering tools or specialized runtimes) are intentionally excluded from this shared base image and should be layered in the app's own `Dockerfile`.

## Published Tags

Defined in [`versions.json`](./versions.json):

| Ruby | Bundler | Runtime Tags | Builder Tags |
| --- | --- | --- | --- |
| `4.1.0` | `4.1.4` | `4.1.0-slim`, `4.1.0`, `4.1-slim`, `4.1` | `4.1.0-slim-builder`, `4.1.0-builder`, `4.1-slim-builder`, `4.1-builder` |
| `3.3.14` (default) | `4.0.3` | `3.3.14-slim`, `3.3.14`, `3.3-slim`, `3.3`, `latest` | `3.3.14-slim-builder`, `3.3.14-builder`, `3.3-slim-builder`, `3.3-builder`, `builder-latest` |
| `3.3.5` | `4.0.3` | `3.3.5-slim`, `3.3.5` | `3.3.5-slim-builder`, `3.3.5-builder` |
| `3.3.4` | `4.0.3` | `3.3.4-slim`, `3.3.4` | `3.3.4-slim-builder`, `3.3.4-builder` |

All images are published to `ghcr.io/ayb/app-ruby-base:<tag>`.

## Adding a New Ruby Version (e.g. Ruby 4.0 / 4.1)

1. Add an entry to [`versions.json`](./versions.json):
   ```json
   {
     "ruby": "4.1.0",
     "bundler": "4.1.0",
     "aliases": ["4.1"],
     "default": false
   }
   ```
2. Open a PR — CI automatically builds and verifies both `builder` and `runtime` targets for every version in `versions.json`.
3. Merge to `master` — `Publish Images` pushes the new tags to GHCR.
4. Once all apps are ready to default to the new Ruby version, move `"default": true` to that entry (and remove retired Ruby versions).
