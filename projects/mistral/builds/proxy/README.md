# Proxy

NGINX-based reverse proxy for Rapydo environments.

This project was extracted from **Rapydo 3.0**.

## Security-oriented dependency baseline

- `nginx:1.30.2-alpine`
- `certbot==5.6.0`

Build-time override example:

```bash
docker build \
  --build-arg NGINX_IMAGE_TAG=1.30.2-alpine \
  --build-arg CERTBOT_VERSION=5.6.0 \
  --build-arg RAPYDO_VERSION=dev \
  --build-arg CURRENT_UID=1000 \
  --build-arg CURRENT_GID=1000 \
  .
```
