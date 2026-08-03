SHELL := /bin/sh

IMAGE ?= diplom-app:local
VERSION ?= dev
PORT ?= 8080
TEST_PORT ?= 18080

.DEFAULT_GOAL := help

.PHONY: help check build test run

help: ## Показать список команд
	@awk 'BEGIN {FS = ":.*## "; printf "Использование: make <цель>\n\n"} /^[a-zA-Z_-]+:.*## / {printf "  %-10s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

check: ## Выполнить статические проверки без Docker
	@sh -n scripts/test-container.sh

build: check ## Собрать контейнерный образ
	docker build --build-arg APP_VERSION="$(VERSION)" --tag "$(IMAGE)" .

test: check ## Собрать и проверить контейнер локально
	@IMAGE="$(IMAGE)" APP_VERSION="$(VERSION)" TEST_PORT="$(TEST_PORT)" sh scripts/test-container.sh

run: build ## Запустить образ на http://127.0.0.1:$(PORT)
	docker run --rm \
		--name diplom-app \
		--read-only \
		--tmpfs /tmp:rw,noexec,nosuid,size=16m \
		--cap-drop ALL \
		--security-opt no-new-privileges:true \
		--publish "127.0.0.1:$(PORT):8080" \
		"$(IMAGE)"
