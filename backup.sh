#!/usr/bin/env bash
set -e
cd "$(dirname "$0")" || exit 1

mkdir -p backups
STAMP=$(date '+%Y-%m-%d_%H-%M-%S')
DB_FILE="backups/tickets_${STAMP}.db" #build the name of the database copy
REPORT_FILE="backups/report_${STAMP}.txt" #build the report the same way as backup

# 1. Back up the SQLite database
cp tickets.db "$DB_FILE"

# 2. prints out a straight
sqlite3 -list -noheader -separator '|' tickets.db < report.sql | ./report > "$REPORT_FILE"

# 3. Log both backup files
echo "$(date '+%F %T') backed up to $DB_FILE and $REPORT_FILE" >> backups/backup.log #appends to the backup.log that that the files were made
echo "Backup saved: $DB_FILE"
echo "Report saved: $REPORT_FILE"
