# dit-bench container image

Build:

```bash
docker build -t YOUR_REGISTRY/dit-bench:latest .
docker push YOUR_REGISTRY/dit-bench:latest
```

Required env:

```bash
USER_TOKEN=...
```

Default encrypted relay:

```bash
USE_TLS_RELAY=1
HOST=127.0.0.1:19308
RELAY_HOST=76.13.212.162
RELAY_PORT=19309
```

Plain relay mode:

```bash
USE_TLS_RELAY=0
HOST=76.13.212.162:19308
```

Run locally on a CUDA host:

```bash
docker run --gpus all --rm \
  -e USER_TOKEN=... \
  -e WORKER_NAME=test1 \
  YOUR_REGISTRY/dit-bench:latest
```

For SaladCloud, use the pushed image and set at least `USER_TOKEN`.
