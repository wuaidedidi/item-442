#!/usr/bin/env bash
set -euo pipefail

export MYSQL_ROOT_PASSWORD="${MYSQL_ROOT_PASSWORD:-root123456}"
export MYSQL_DATABASE="${MYSQL_DATABASE:-classroom_db}"
export MYSQL_USER="${MYSQL_USER:-classroom}"
export MYSQL_PASSWORD="${MYSQL_PASSWORD:-classroom123}"
export MYSQL_ROOT_HOST="${MYSQL_ROOT_HOST:-%}"

export DB_HOST="${DB_HOST:-127.0.0.1}"
export DB_PORT="${DB_PORT:-3306}"
export DB_NAME="${DB_NAME:-${MYSQL_DATABASE}}"
export DB_USER="${DB_USER:-${MYSQL_USER}}"
export DB_PASSWORD="${DB_PASSWORD:-${MYSQL_PASSWORD}}"
export JWT_SECRET="${JWT_SECRET:-ClassroomManagementSystem2024SecretKey}"
export JWT_EXPIRATION="${JWT_EXPIRATION:-86400000}"

mkdir -p /var/run/mysqld /app/uploads
chown -R mysql:mysql /var/run/mysqld /var/lib/mysql || true

cleanup() {
    echo "Stopping classroom services..."
    if [[ -n "${APP_PID:-}" ]] && kill -0 "$APP_PID" 2>/dev/null; then
        kill "$APP_PID" 2>/dev/null || true
    fi
    nginx -s quit 2>/dev/null || true
    if [[ -n "${MYSQL_PID:-}" ]] && kill -0 "$MYSQL_PID" 2>/dev/null; then
        mysqladmin shutdown -h 127.0.0.1 -uroot -p"${MYSQL_ROOT_PASSWORD}" 2>/dev/null || kill "$MYSQL_PID" 2>/dev/null || true
    fi
}
trap cleanup SIGTERM SIGINT EXIT

echo "Starting MySQL on port 3306..."
docker-entrypoint.sh mysqld \
    --character-set-server=utf8mb4 \
    --collation-server=utf8mb4_unicode_ci \
    --bind-address=0.0.0.0 &
MYSQL_PID=$!

until MYSQL_PWD="${MYSQL_ROOT_PASSWORD}" mysqladmin ping -h 127.0.0.1 -uroot --silent >/dev/null 2>&1; do
    if ! kill -0 "$MYSQL_PID" 2>/dev/null; then
        wait "$MYSQL_PID"
        exit 1
    fi
    sleep 2
done
echo "MySQL is ready on port 3306"

nginx
echo "Nginx frontend is listening on port 3000"

echo "Starting Spring Boot API on port 8000..."
java \
    -Dfile.encoding=UTF-8 \
    -Dsun.jnu.encoding=UTF-8 \
    -jar /app/backend/app.jar &
APP_PID=$!

until curl -fsS http://127.0.0.1:8000/api/health >/dev/null 2>&1; do
    if ! kill -0 "$APP_PID" 2>/dev/null; then
        wait "$APP_PID"
        exit 1
    fi
    sleep 2
done

echo "Spring Boot API is healthy on port 8000"
echo "Classroom Information Management is ready: http://localhost:3000"
wait -n "$MYSQL_PID" "$APP_PID"
