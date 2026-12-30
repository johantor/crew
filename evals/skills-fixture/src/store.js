import { db } from './db.js';

export const markDone = (id) => db.query('UPDATE jobs SET state = $1 WHERE id = $2', ['done', id]);

export const markDead = (id, reason) =>
  db.query('UPDATE jobs SET state = $1, reason = $2 WHERE id = $3', ['dead', reason, id]);
