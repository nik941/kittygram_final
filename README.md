# Kittygram: Docker и CI/CD

Kittygram — приложение для публикации фотографий котиков и их достижений.
Django REST Framework обслуживает API и админку, React — интерфейс.
PostgreSQL хранит данные, Nginx раздаёт фронтенд, статику и изображения.

## Локальный запуск

Нужны Git, Docker Engine и Docker Compose v2 или новее.

```bash
git clone https://github.com/nik941/kittygram_final.git
cd kittygram_final
cp .env.example .env
```

В `.env` замените `SECRET_KEY` и `POSTGRES_PASSWORD` на собственные случайные
значения. Для каждого можно сгенерировать отдельную строку командой:

```bash
python3 -c 'import secrets; print(secrets.token_urlsafe(48))'
```

Запуск:

```bash
docker compose up --build --wait
```

Приложение: http://localhost:9000/.
Админка: http://localhost:9000/admin/.

```bash
docker compose exec backend python manage.py createsuperuser
```

Контейнеры: `db`, `backend`, `frontend`, `gateway`. Backend дожидается
готовности PostgreSQL, применяет миграции, собирает статику и запускает Gunicorn.
Frontend копирует готовую сборку в общий том и завершается с кодом 0 — это
ожидаемое поведение. Gateway запускается после готовности backend и копирования
фронтенда. Порт 9000 доступен только на локальном компьютере.

Именованные тома:

- `pg_data` — база данных;
- `static` — сборка React и статика Django;
- `media` — пользовательские изображения.

Обычная остановка сохраняет данные:

```bash
docker compose down
```

Команда `docker compose down --volumes` удаляет также базу и загруженные файлы;
используйте её только для одноразового тестового окружения.

## Проверки

```bash
docker compose exec backend python manage.py check
docker compose exec backend python manage.py test cats
docker compose exec backend python manage.py makemigrations --check --dry-run
```

Инфраструктурные тесты находятся в корне репозитория и запускаются
на хосте или в GitHub Actions:

```bash
python3.10 -m venv venv
source venv/bin/activate
pip install -r backend/requirements.txt ruff==0.17.6
ruff check backend
set -a
. ./.env
set +a
pytest tests/test_files.py -k 'not deploy_info_file_content'
```

Для frontend (Node.js 18):

```bash
cd frontend
npm ci
CI=true npm test -- --watchAll=false
npm run build
```

Файл `.github/workflows/main.yml` запускает проверки Ruff, Django,
миграций, тесты backend и frontend, сборку React и проверку всех контейнеров.
Интеграционная проверка обращается к интерфейсу, админке, статике и API через
Nginx. Копия workflow для учебной проверки — `kittygram_workflow.yml`.

## Публикация образов и Telegram

В GitHub откройте Settings → Secrets and variables → Actions и добавьте
Repository secrets:

| Имя | Значение |
| --- | --- |
| `DOCKERHUB_USERNAME` | Логин Docker Hub |
| `DOCKERHUB_TOKEN` | Токен Docker Hub с правом записи образов |
| `TELEGRAM_TOKEN` | Токен своего бота |
| `TELEGRAM_TO` | ID чата с ботом |

У форка может потребоваться включить GitHub Actions во вкладке Actions.
После успешных тестов пуш в `main` публикует три образа:
`<логин>/kittygram_backend`, `<логин>/kittygram_frontend`,
`<логин>/kittygram_gateway`. Образы получают теги `latest` и SHA коммита.
После успешной публикации всех трёх образов workflow отправляет сообщение в
указанный чат Telegram. Для pull request выполняются проверки без публикации
и отправки сообщений. Токены и `.env` не должны попадать в репозиторий.
Без настроенных аккаунтов и secrets публикация и уведомление не выполнятся:
эти части задания требуют отдельной настройки аккаунтов.

Для запуска опубликованных образов:

```bash
export DOCKERHUB_USERNAME=nikitakarasev
docker compose -f docker-compose.production.yml pull
docker compose -f docker-compose.production.yml up --wait
```

Не запускайте локальную и production-конфигурацию одновременно с одним и тем
же портом. Для обеих конфигураций используются одинаковые настройки и тома.

## Расширенные тесты из шаблона

Текущий чек-лист курса требует работающий localhost и образы Docker Hub.
В исходном шаблоне также есть проверки Taski и Kittygram по HTTPS на одном
удалённом сервере. Они требуют реально работающих доменов из предыдущих уроков.
Когда такой сервер настроен, скопируйте `tests.yml.example` в `tests.yml`,
укажите свои настоящие адреса и логин Docker Hub, затем запустите `pytest` из
корня. До настройки сервера эти проверки доступности пройти не могут.
