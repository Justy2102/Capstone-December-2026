SELECT c.name, t.id, t.title, t.priority, t.status
FROM clients c
JOIN tickets t ON t.client_id = c.id
ORDER BY c.name, t.id;
