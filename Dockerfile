# Dockerfile
# syntax=docker/dockerfile:1
ARG NGINX_VERSION=1.26.3
ARG ZSTD_MODULE_VERSION=0.1.1

FROM alpine:3.21 AS builder

ARG NGINX_VERSION
ARG ZSTD_MODULE_VERSION

RUN apk add --no-cache \
    build-base \
    pcre2-dev \
    zstd-dev \
    git \
    curl

WORKDIR /tmp

RUN curl -fSL "https://nginx.org/download/nginx-${NGINX_VERSION}.tar.gz" | tar -xz && \
    git clone --depth 1 --branch "v${ZSTD_MODULE_VERSION}" https://github.com/tokers/zstd-nginx-module.git

WORKDIR /tmp/nginx-${NGINX_VERSION}

# remove HTML
RUN sed -i '/ngx_http_send_special_response(ngx_http_request_t \*r,/!b;n;c\    r->headers_out.content_length_n = 0; return ngx_http_send_header(r);' src/http/ngx_http_special_response.c

# remove legacy module
RUN ./configure \
    --prefix=/etc/nginx \
    --sbin-path=/usr/sbin/nginx \
    --conf-path=/etc/nginx/nginx.conf \
    --pid-path=/var/run/nginx.pid \
    --lock-path=/var/run/nginx.lock \
    --error-log-path=/var/log/nginx/error.log \
    --http-log-path=/var/log/nginx/access.log \
    --user=nginx \
    --group=nginx \
    --without-http_charset_module \
    --without-http_auth_basic_module \
    --without-http_gzip_module \
    --without-http_fastcgi_module \
    --without-http_uwsgi_module \
    --without-http_scgi_module \
    --without-http_autoindex_module \
    --without-http_ssi_module \
    --without-http_empty_gif_module \
    --without-http_browser_module \
    --without-http_memcached_module \
    --without-http_mirror_module \
    --without-http_userid_module \
    --without-http_geo_module \
    --without-http_referer_module \
    --without-http_split_clients_module \
    --add-module=/tmp/zstd-nginx-module \
    && make -j$(nproc)

# image B (CSR)
FROM alpine:3.21 AS csr

RUN apk add --no-cache \
    pcre2 \
    zstd-libs && \
    addgroup -g 101 -S nginx && \
    adduser -S -D -H -u 101 -h /var/cache/nginx -s /sbin/nologin -G nginx -g nginx nginx && \
    mkdir -p /var/log/nginx /var/run /etc/nginx && \
    ln -sf /dev/stdout /var/log/nginx/access.log && \
    ln -sf /dev/stderr /var/log/nginx/error.log

COPY --from=builder /tmp/nginx-*/objs/nginx /usr/sbin/nginx
COPY mime.conf /etc/nginx/mime.conf
COPY nginx.conf /etc/nginx/nginx.conf

STOPSIGNAL SIGQUIT

CMD ["nginx", "-g", "daemon off;"]