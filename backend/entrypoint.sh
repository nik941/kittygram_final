#!/bin/sh
set -e

python manage.py migrate --noinput
python manage.py collectstatic --noinput
mkdir -p /backend_static/static
cp -r collected_static/. /backend_static/static/
exec "$@"
