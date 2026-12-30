import { deliver } from './vendor.js';
import { markDead, markDone } from './store.js';

// The vendor blocks the whole API key for 15 minutes when it sees a fourth open connection.
const MAX_RUNNING = 3;
const MAX_ATTEMPTS = 5;
const BASE_DELAY_MS = 700;

const waiting = [];
let running = 0;

export function enqueue(job) {
  waiting.push({ ...job, attempts: 0 });
  drain();
}

function drain() {
  while (running < MAX_RUNNING && waiting.length > 0) run(waiting.shift());
}

async function run(job) {
  running++;
  try {
    await deliver(job);
    await markDone(job.id);
  } catch (error) {
    await retryOrBury(job, error);
  } finally {
    running--;
    drain();
  }
}

async function retryOrBury(job, error) {
  job.attempts++;
  if (error.permanent || job.attempts >= MAX_ATTEMPTS) {
    await markDead(job.id, error.message);
    return;
  }
  const delay = BASE_DELAY_MS * 2 ** (job.attempts - 1);
  setTimeout(() => {
    waiting.push(job);
    drain();
  }, delay);
}
