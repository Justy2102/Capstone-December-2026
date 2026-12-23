# IT Support Ticket Management System

My intern capstone project (December 2026): a menu-driven ticket system for Linux, built with Bash, SQLite and C.

## Features

- Add, close and remove tickets
- Reports sorted by priority, client, status or ticket ID, with summary totals
- Custom SQL queries
- Backups of the database and report, with a log
- Restore from a backup, keeping a safety copy of the current database

## Requirements

Bash, `gcc` and `sqlite3`.

## Getting started

```bash
gcc -Wall -o report report.c
bash manager.sh
```

`manager.sh` creates `tickets.db` from `tickets.sql` if it doesn’t exist.

## Files

| File | Purpose |
| --- | --- |
| `manager.sh` | Main menu |
| `tickets.sql` | Database tables and sample data |
| `report.sql` | Joins tickets to clients |
| `report.c` | Sorts tickets and prints the report |
| `backup.sh` | Saves a timestamped database copy and report |
| `restore.sh` | Restores the newest or a chosen backup |

## Backup and restore

```bash
./backup.sh
./restore.sh --list
./restore.sh backups/<file>.db
```

To schedule backups, run `crontab -e` and add (here, daily at 17:00):

```
0 17 * * * /path/to/project/backup.sh >> /path/to/project/cron.log 2>&1
```
