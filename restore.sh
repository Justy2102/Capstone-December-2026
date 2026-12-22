#!/bin/bash
# restore.sh - restore the ticket database from a backup.
#
# Usage:  ./restore.sh                      restore the newest backup
#         ./restore.sh backups/<file>.db    restore a specific backup
#         ./restore.sh --list               just list the backups
set -e #Stop if command fails
cd "$(dirname "$0")"
# $1 is the first argument typed after the scripts name
if [ "$1" = "--list" ]; then #is the first word typed after the script name
    ls -lt backups/tickets_*.db #long listed and time(newest first)
    exit 0
fi

# Pick the backup: the one you named, or the newest one
if [ -n "$1" ]; then #checks to see if you typed something after script name -n means not empty
    BACKUP="$1" #then use that file
else
#list backups newest first, take the first one and remember its name 2>/dev/null hides errors
    BACKUP=$(ls -t backups/tickets_*.db 2>/dev/null | head -1)
fi
#if there is no name or no such file
if [ -z "$BACKUP" ] || [ ! -f "$BACKUP" ]; then
    echo "No backup found." #say so
    exit 1 #quit with an error
fi

# keeps a safety copy before replacing it
if [ -f tickets.db ]; then #is there a current database
    cp tickets.db tickets_before_restore.db #copy it aside, so you can undo restore
fi

# Restore, then check that it worked
cp "$BACKUP" tickets.db #copy the chosen backup over the current database
COUNT=$(sqlite3 tickets.db "SELECT COUNT(*) FROM tickets;") #count the tickets in the restored database
echo "Restored from $BACKUP ($COUNT tickets)" #report which backup was used and how many tickets it holds
echo "$(date '+%F %T') restored from $BACKUP" >> backups/backup.log #add a dated line to the end of the logbook
