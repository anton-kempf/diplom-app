# diplom-app

Тестовое приложение для дипломного проекта по профессии «DevOps-инженер».
Nginx отдаёт статическую страницу с версией сборки и используется для проверки
полного цикла доставки приложения в Kubernetes.

Инфраструктура описана в репозитории
[`diplom-infra`](https://github.com/anton-kempf/diplom-infra).

## Возможности

- статическая страница без внешних зависимостей;
- endpoint `GET /healthz`;
- версия сборки, передаваемая через `APP_VERSION`;
- запуск nginx от непривилегированного пользователя на порту `8080`;
- read-only root filesystem и отключённые Linux capabilities;
- автоматическая сборка, публикация в Yandex Container Registry и деплой в
  Kubernetes.

## Структура

```text
.
├── .github/workflows/ci-cd.yml
├── nginx/nginx.conf
├── scripts/test-container.sh
├── site/
├── Dockerfile
└── Makefile
```

## Локальный запуск

Потребуются Docker, `make` и `curl`.

Проверка shell-скриптов:

```bash
make check
```

Сборка образа:

```bash
make build VERSION=dev IMAGE=diplom-app:dev
```

Запуск:

```bash
make run VERSION=dev IMAGE=diplom-app:dev PORT=8080
curl http://127.0.0.1:8080/healthz
```

Полный тест собирает контейнер, запускает его с основными ограничениями
безопасности, а затем проверяет страницу, `/healthz`, HTTP-заголовки и запрет
метода `POST`:

```bash
make test VERSION=dev IMAGE=diplom-app:test
```

## CI/CD

Workflow [`.github/workflows/ci-cd.yml`](.github/workflows/ci-cd.yml)
запускается на push и pull request.

| Событие | Результат |
|---|---|
| pull request | сборка и тест контейнера |
| push в ветку | публикация `sha-<commit SHA>` |
| push в `main` | публикация SHA-тега и `latest` |
| Git-тег `v*` | публикация тега версии и деплой в Kubernetes |

Перед выпуском версии SHA-образ соответствующего коммита уже должен находиться
в реестре. При создании релиза существующий SHA-тег не перезаписывается:
workflow публикует отдельный тег версии, например `v1.0.0`.

Для деплоя используется окружение GitHub `production`. После обновления образа
workflow дожидается готовности Deployment, затем проверяет `/healthz` и версию
на главной странице.

## Релиз

Версия [`v1.0.0`](https://github.com/anton-kempf/diplom-app/releases/tag/v1.0.0)
опубликована в образе
`cr.yandex/crpblr19glrhtb26f49r/diplom-app:v1.0.0` и развёрнута по адресу
[http://app.81.26.181.130.sslip.io](http://app.81.26.181.130.sslip.io).

[Релизный запуск GitHub Actions](https://github.com/anton-kempf/diplom-app/actions/runs/30832796449)
включает тест контейнера, публикацию образа, обновление Deployment и проверку
приложения через внешний ingress.

## Настройки GitHub Actions

| Тип | Имя | Назначение |
|---|---|---|
| Variable | `YC_REGISTRY_ID` | идентификатор Yandex Container Registry |
| Secret | `YC_REGISTRY_KEY_JSON` | ключ сервисного аккаунта для публикации образов |
| Environment secret | `KUBE_CONFIG_B64` | kubeconfig ServiceAccount для namespace `diplom-app` |

Задача деплоя запускается на runner с меткой `diplom-deploy`, у которого есть
сетевой доступ к Kubernetes API. Сервисный аккаунт может только обновлять
Deployment приложения и читать состояние rollout.
