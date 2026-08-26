#!/bin/sh
set -eu

backup_dir=/backups
retention_days=7
max_backups=7

umask 077
mkdir -p "$backup_dir"

prune_backups() {
  # -mtime +6 removes files once they are at least seven full days old.
  find "$backup_dir" -type f -name '*.dump' -mtime +6 -exec rm -f {} \;

  # Also cap the collection at seven files in case the service is restarted
  # or the host clock changes during a day.
  find "$backup_dir" -type f -name '*.dump' -print \
    | sort -r \
    | sed -n "$((max_backups + 1)),\$p" \
    | while IFS= read -r old_backup; do
        [ -n "$old_backup" ] && rm -f "$old_backup"
      done
}

while :; do
  backup_day=$(date -u +%Y%m%d)
  existing_backup=$(find "$backup_dir" -type f -name "*_${backup_day}T*.dump" -print -quit)

  if [ -z "$existing_backup" ]; then
    timestamp=$(date -u +%Y%m%dT%H%M%SZ)
    database_label=$(printf '%s' "$PGDATABASE" | tr -c 'A-Za-z0-9_.-' '_')
    final_path="$backup_dir/${database_label}_${timestamp}.dump"
    temporary_path="${final_path}.tmp"

    echo "Creating PostgreSQL backup: $final_path"
    if pg_dump \
      --format=custom \
      --compress=9 \
      --no-owner \
      --no-privileges \
      --file="$temporary_path"; then
      mv "$temporary_path" "$final_path"
      echo "PostgreSQL backup completed."
    else
      rm -f "$temporary_path"
      echo "PostgreSQL backup failed." >&2
      exit 1
    fi
  fi

  prune_backups
  echo "Backup check complete; retaining no more than $retention_days days and $max_backups files."
  sleep 3600
done
