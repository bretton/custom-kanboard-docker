#!/bin/sh
set -eu

import_dir=/importdb
import_file=
import_count=0

mkdir -p "$import_dir"

for candidate in "$import_dir"/*.dump "$import_dir"/*.backup "$import_dir"/*.sql; do
  [ -f "$candidate" ] || continue
  import_file=$candidate
  import_count=$((import_count + 1))
done

if [ "$import_count" -eq 0 ]; then
  echo "No PostgreSQL import file found; continuing without a restore."
  exit 0
fi

if [ "$import_count" -gt 1 ]; then
  echo "More than one PostgreSQL import file was found in $import_dir." >&2
  echo "Leave exactly one .dump, .backup, or .sql file to continue." >&2
  exit 1
fi

echo "Restoring PostgreSQL database from: $import_file"

case "$import_file" in
  *.dump|*.backup)
    pg_restore \
      --clean \
      --if-exists \
      --no-owner \
      --no-privileges \
      --single-transaction \
      --exit-on-error \
      --dbname="$PGDATABASE" \
      "$import_file"
    ;;
  *.sql)
    psql \
      --set=ON_ERROR_STOP=1 \
      --single-transaction \
      --dbname="$PGDATABASE" \
      --file="$import_file"
    ;;
esac

mv "$import_file" "${import_file}.imported"
echo "PostgreSQL restore completed; the import file was marked as imported."
