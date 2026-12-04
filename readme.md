# Optimized Nginx by Fuyeor

An optimized Nginx image maintained by Fuyeor.

## What's changed

- Removed redundant modules to reduce the attack surface and image size. The removed modules include auth_basic, fastcgi, uwsgi, scgi, autoindex, ssi, empty_gif, browser, memcached, mirror, userid, geo, referer, and split_clients.
- Optimized built-in MIME types: legacy file types have been removed, and `.ffm` (`text/ffm`) is added natively. Shipped in `/etc/nginx/mime.conf`.
- No bundled HTML: no default error pages, welcome page, or onboarding content.
- Native zstd compression support via [tokers/zstd-nginx-module](https://github.com/tokers/zstd-nginx-module), a more efficient alternative to gzip.

## Image

A single image is provided: **`ghcr.io/fuyeor/nginx:alpine`** — the modules listed above are removed.

> Note: This image does not include PHP/FastCGI support and is not intended for running PHP applications.

## Usage

If your setup does not use any of the removed modules, you can use this image as usual. If you rely on a removed module, please continue using the official `nginx:alpine` image.

In your Dockerfile:

```dockerfile
FROM ghcr.io/fuyeor/nginx:alpine AS runner

# Copy your build artifacts into `/dist`
COPY --from=builder /app/{name}/dist /usr/share/nginx/dist
```

The default CSR App configuration is already built into [nginx.conf](./nginx.conf).
