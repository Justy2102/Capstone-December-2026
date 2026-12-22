DROP TABLE IF EXISTS notes;
DROP TABLE IF EXISTS tickets;
DROP TABLE IF EXISTS clients;

CREATE TABLE clients (
  id   INTEGER PRIMARY KEY,
  name TEXT NOT NULL
);
CREATE TABLE tickets (
  id        INTEGER PRIMARY KEY,
  client_id INTEGER NOT NULL REFERENCES clients(id),
  title     TEXT NOT NULL,
  priority  TEXT NOT NULL,
  status    TEXT NOT NULL
);

INSERT INTO clients (id, name) VALUES
  (1, 'Mars Ltd'), (2, 'Koopman Logistics'), (3, 'MDM Auto Group'), (4, 'MacAllister Financial');

INSERT INTO tickets (id, client_id, title, priority, status) VALUES
  (1, 1, 'VPN down',                 'high',   'closed'),
  (2, 1, 'Printer offline',          'low',    'open'),
  (3, 1, 'New laptop setup',         'medium', 'open'),
  (4, 2, 'Email not syncing',        'high',   'open'),
  (5, 2, 'Slow file server',         'medium', 'closed'),
  (6, 3, 'Backup job failed',        'high',   'open'),
  (7, 3, 'Password reset',           'low',    'closed'),
  (8, 4, 'Firewall rule request',    'medium', 'open'),
  (9, 4, 'Wi-Fi drops in boardroom', 'medium', 'open'),
  (10, 4, 'Antivirus renewal',       'low',    'closed');

