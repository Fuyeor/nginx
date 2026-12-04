# Dockerfile
# syntax=docker/dockerfile:1
ARG NGINX_VERSION=1.31.10
ARG ZSTD_MODULE_VERSION=0.1.1

FROM alpine:3.21 AS builder

ARG NGINX_VERSION
ARG ZSTD_MODULE_VERSION

RUN apk add --no-cache \
    build-base \
    pcre2-dev \
    openssl-dev \
    zstd-dev \
    zlib-dev \
    git \
    curl

WORKDIR /tmp

RUN curl -fSL "https://nginx.org/download/nginx-${NGINX_VERSION}.tar.gz" | tar -xz && \
    git clone --depth 1 --branch "${ZSTD_MODULE_VERSION}" https://github.com/tokers/zstd-nginx-module.git

WORKDIR /tmp/nginx-${NGINX_VERSION}

RUN sed -i 's/rc = ngx_http_send_header(r);/r->headers_out.content_length_n = 0; r->header_only = 1; rc = ngx_http_send_header(r);/g' src/http/ngx_http_special_response.c

RUN ./configure \
    --prefix=/etc/nginx \
    --sbin-path=/usr/sbin/nginx \
    --conf-path=/etc/nginx/nginx.conf \
    --pid-path=/var/run/nginx.pid \
    --lock-path=/var/run/nginx.lock \
    --error-log-path=/var/log/nginx/error.log \
    --http-log-path=/var/log/nginx/access.log \
    --http-client-body-temp-path=/tmp/client_temp \
    --http-proxy-temp-path=/tmp/proxy_temp \
    --user=nginx \
    --group=nginx \
    --with-http_ssl_module \
    --with-http_v2_module \
    --with-http_realip_module \
    --without-http_auth_basic_module \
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

FROM alpine:3.21

RUN apk add --no-cache \
    pcre2 \
    openssl \
    zlib \
    zstd-libs && \
    addgroup -g 101 -S nginx && \
    adduser -S -D -H -u 101 -h /var/cache/nginx -s /sbin/nologin -G nginx -g nginx nginx && \
    mkdir -p /var/log/nginx /var/run /etc/nginx /etc/nginx/conf.d /usr/share/nginx/dist /tmp/client_temp /tmp/proxy_temp && \
    ln -sf /dev/stdout /var/log/nginx/access.log && \
    ln -sf /dev/stderr /var/log/nginx/error.log

COPY --from=builder /tmp/nginx-*/objs/nginx /usr/sbin/nginx

# also copy mime.conf outside the mounted area to /etc/mime.conf
COPY mime.conf /etc/nginx/mime.conf
COPY mime.conf /etc/mime.conf
COPY nginx.conf /etc/nginx/nginx.conf

EXPOSE 80
STOPSIGNAL SIGQUIT

CMD ["nginx", "-g", "daemon off;"]