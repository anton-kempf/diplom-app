#!/bin/sh

set -eu

IMAGE=${IMAGE:-diplom-app:test}
APP_VERSION=${APP_VERSION:-test-local}
TEST_PORT=${TEST_PORT:-18080}
CONTAINER="diplom-app-test-$$"

cleanup() {
    docker rm -f "$CONTAINER" >/dev/null 2>&1 || true
}
trap cleanup EXIT INT TERM

docker build \
    --build-arg "APP_VERSION=${APP_VERSION}" \
    --tag "$IMAGE" \
    .

docker run --detach \
    --name "$CONTAINER" \
    --read-only \
    --tmpfs /tmp:rw,noexec,nosuid,size=16m \
    --cap-drop ALL \
    --security-opt no-new-privileges:true \
    --publish "127.0.0.1:${TEST_PORT}:8080" \
    "$IMAGE" >/dev/null

attempt=0
until [ "$attempt" -ge 30 ]; do
    if curl --fail --silent "http://127.0.0.1:${TEST_PORT}/healthz" \
        | grep -qx 'ok'; then
        break
    fi
    attempt=$((attempt + 1))
    sleep 1
done

if [ "$attempt" -ge 30 ]; then
    docker logs "$CONTAINER" >&2 || true
    printf 'ERROR: контейнер не стал healthy за 30 секунд\n' >&2
    exit 1
fi

curl --fail --silent "http://127.0.0.1:${TEST_PORT}/" \
    | grep -Fq "$APP_VERSION"

headers=$(curl --fail --silent --head "http://127.0.0.1:${TEST_PORT}/")
printf '%s\n' "$headers" | tr -d '\r' \
    | grep -Eiq '^X-Content-Type-Options: nosniff$'

status=$(curl --silent --output /dev/null --write-out '%{http_code}' \
    --request POST "http://127.0.0.1:${TEST_PORT}/healthz")
[ "$status" = '405' ]

printf 'OK: контейнер доступен, версия %s встроена в страницу\n' "$APP_VERSION"
