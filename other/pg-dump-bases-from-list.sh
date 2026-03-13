#!/bin/bash

HOST="host"
PORT="port"
USER="user"

DB_LIST_FILE="path_to_db_list"
BACKUP_DIR="path_to_dump_folder"
DATE=$(date +%F)

while IFS= read -r DB_NAME; do
  if [ -z "$DB_NAME" ]; then
    continue
  fi

  DUMP_FILE="$BACKUP_DIR/${DB_NAME}_${DATE}.sql.gz"
  echo "Dumping DB: $DB_NAME -> $DUMP_FILE"

  /usr/lib/postgresql/16/bin/pg_dump -h "$HOST" -p "$PORT" -U "$USER" "$DB_NAME" > "$DUMP_FILE"

  if [ $? -eq 0 ]; then
    echo "Dump for $DB_NAME succeed."
  else
    echo "Error while dumping $DB_NAME."
  fi
done < "$DB_LIST_FILE"

echo "All done successfully."