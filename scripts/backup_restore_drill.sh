#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

export DATABASE_HOST="${DATABASE_HOST:-127.0.0.1}"
export DATABASE_PORT="${DATABASE_PORT:-55432}"
export DATABASE_USERNAME="${DATABASE_USERNAME:-rails_saas_kit}"
export DATABASE_PASSWORD="${DATABASE_PASSWORD:-rails_saas_kit}"
export PGPASSWORD="$DATABASE_PASSWORD"

LOG_DIR="tmp/verify"
mkdir -p "$LOG_DIR"
LOG="$LOG_DIR/backup-restore.log"
DUMP="$LOG_DIR/backup-restore.sql"
RESTORE_DB="rails_saas_kit_restore_drill"
SOURCE_DB="${SOURCE_DB:-rails_saas_kit_development}"

exec > >(tee "$LOG") 2>&1

echo "==> Backup/restore drill started at $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "Source DB: $SOURCE_DB (disposable local dev DB)"
echo "Restore DB: $RESTORE_DB (temporary)"

psql -h "$DATABASE_HOST" -p "$DATABASE_PORT" -U "$DATABASE_USERNAME" -d postgres -v ON_ERROR_STOP=1 -c "DROP DATABASE IF EXISTS \"$RESTORE_DB\";"
psql -h "$DATABASE_HOST" -p "$DATABASE_PORT" -U "$DATABASE_USERNAME" -d postgres -v ON_ERROR_STOP=1 -c "CREATE DATABASE \"$RESTORE_DB\" OWNER \"$DATABASE_USERNAME\";"

echo "==> Dumping $SOURCE_DB"
pg_dump -h "$DATABASE_HOST" -p "$DATABASE_PORT" -U "$DATABASE_USERNAME" -d "$SOURCE_DB" --format=plain --no-owner --no-privileges --file="$DUMP"
echo "Dump size: $(wc -c < "$DUMP") bytes"

echo "==> Restoring to $RESTORE_DB"
# Filter server-version-specific SETs that may not be recognized by the target server.
sed '/transaction_timeout/d' "$DUMP" | psql -h "$DATABASE_HOST" -p "$DATABASE_PORT" -U "$DATABASE_USERNAME" -d "$RESTORE_DB" -v ON_ERROR_STOP=1 -q

echo "==> Verifying restored schema/data"
# Compare table counts for representative tenant tables.
TABLES=(organizations users memberships projects tasks audit_events subscriptions api_keys notifications)
for t in "${TABLES[@]}"; do
  src=$(psql -h "$DATABASE_HOST" -p "$DATABASE_PORT" -U "$DATABASE_USERNAME" -d "$SOURCE_DB" -tAc "SELECT COUNT(*) FROM $t;" 2>/dev/null || echo "missing")
  dst=$(psql -h "$DATABASE_HOST" -p "$DATABASE_PORT" -U "$DATABASE_USERNAME" -d "$RESTORE_DB" -tAc "SELECT COUNT(*) FROM $t;" 2>/dev/null || echo "missing")
  echo "table=$t source=$src restored=$dst"
  if [ "$src" != "$dst" ]; then
    echo "MISMATCH for $t" >&2
    exit 1
  fi
done

# Basic integrity check: PK/FK presence on restored DB.
psql -h "$DATABASE_HOST" -p "$DATABASE_PORT" -U "$DATABASE_USERNAME" -d "$RESTORE_DB" -tAc "SELECT COUNT(*) FROM information_schema.table_constraints WHERE constraint_type IN ('PRIMARY KEY','FOREIGN KEY');" | sed 's/^/restored_constraints=/'

echo "==> Cleanup temporary restore DB"
psql -h "$DATABASE_HOST" -p "$DATABASE_PORT" -U "$DATABASE_USERNAME" -d postgres -v ON_ERROR_STOP=1 -c "DROP DATABASE IF EXISTS \"$RESTORE_DB\";"

echo "==> Backup/restore drill PASS $(date -u +%Y-%m-%dT%H:%M:%SZ)"
