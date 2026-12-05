#!/bin/bash

# Переменные
BACKUP_DIR="$HOME/infra-lab/backups"
DATE=$(date +"%Y-%m-%d_%H-%M-%S")
LOG_FILE="$BACKUP_DIR/backup.log"

mkdir -p "$BACKUP_DIR"

echo "=== [$DATE] Starting backup and health check ===" >> "$LOG_FILE"

# 1. Дамп базы данных PostgreSQL из Docker-контейнера
docker exec app-db pg_dump -U admin appdb > "$BACKUP_DIR/db_$DATE.sql"
if [ $? -eq 0 ]; then
    echo "[OK] Database dump created: db_$DATE.sql" >> "$LOG_FILE"
else
    echo "[ERROR] Database dump failed!" >> "$LOG_FILE"
fi

# 2. Архивация файлов сайта и конфига
tar -czf "$BACKUP_DIR/files_$DATE.tar.gz" -C "$HOME/infra-lab" site nginx-proxy.conf docker-compose.yml
echo "[OK] Project files archived: files_$DATE.tar.gz" >> "$LOG_FILE"

# 3. Проверка заполненности корневого диска
DISK_USAGE=$(df / | tail -1 | awk '{print $5}' | sed 's/%//')
if [ "$DISK_USAGE" -gt 85 ]; then
    echo "[WARNING] Disk usage is critical: ${DISK_USAGE}%" >> "$LOG_FILE"
else
    echo "[OK] Disk usage is normal: ${DISK_USAGE}%" >> "$LOG_FILE"
fi

# 4. Очистка бэкапов старше 7 дней
find "$BACKUP_DIR" -type f \( -name "*.sql" -o -name "*.tar.gz" \) -mtime +7 -delete
echo "[OK] Old backups rotation completed" >> "$LOG_FILE"
