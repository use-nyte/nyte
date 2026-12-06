---
title: Install Nyte
sidebar_position: 1
slug: /
---

Use the combined Nyte image to run the web app and its backend on one port. Install Docker, then run:

```bash
docker run --rm \
  -p 127.0.0.1:52470:52470 \
  --volume nyte-data:/data \
  ghcr.io/use-nyte/nyte:nightly
```

Open [http://localhost:52470](http://localhost:52470). This example binds to loopback so you can try Nyte on the same machine.
To check that the process is responding, request `http://localhost:52470/health/live`.
The named `nyte-data` volume keeps the SQLite database across container replacements.

## Container images

| Image | Container port | Purpose |
| --- | --- | --- |
| `ghcr.io/use-nyte/nyte` | `52470` | Web app and API on one origin |
| `ghcr.io/use-nyte/nyte-server` | `52470` | Standalone NestJS backend |
| `ghcr.io/use-nyte/nyte-web` | `52471` | Static web app with a backend liveness proxy |

For a split deployment, attach the server and web containers to the same Docker network, give the
server the alias `nyte-server`, and set `NYTE_SERVER_URL=http://nyte-server:52470` in the web container.
Mount the data volume at `/data` in the server container. A host directory mounted
there must be writable by the container's `node` user.

## Image tags

- `nightly` follows successful builds from the main branches.
- `sha-…` identifies the packaging, server, and web revisions used for a successful nightly build.
- Version tags and `latest` are published by successful versioned packaging builds.

[Build and smoke-test the images from source on GitHub](https://github.com/use-nyte/nyte#build-and-test-locally).
