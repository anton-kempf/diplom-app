# syntax=docker/dockerfile:1

FROM nginx:1.28-alpine

ARG APP_VERSION=dev

LABEL org.opencontainers.image.title="diplom-app" \
      org.opencontainers.image.description="Static application for the Netology DevOps diploma" \
      org.opencontainers.image.version="${APP_VERSION}"

COPY nginx/nginx.conf /etc/nginx/nginx.conf
COPY --chown=nginx:nginx site/ /usr/share/nginx/html/

RUN test -n "${APP_VERSION}" \
    && case "${APP_VERSION}" in *[!A-Za-z0-9._+-]*) exit 1 ;; esac \
    && grep -q '__APP_VERSION__' /usr/share/nginx/html/index.html \
    && sed -i "s/__APP_VERSION__/${APP_VERSION}/g" /usr/share/nginx/html/index.html \
    && ! grep -q '__APP_VERSION__' /usr/share/nginx/html/index.html

USER nginx

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -q -O - http://127.0.0.1:8080/healthz | grep -qx 'ok'

STOPSIGNAL SIGQUIT

ENTRYPOINT ["nginx"]
CMD ["-g", "daemon off;"]
