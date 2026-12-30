export async function deliver(job) {
  const response = await fetch('https://vendor.example/messages', {
    method: 'POST',
    body: JSON.stringify(job.payload),
  });
  if (response.ok) return;
  const error = new Error(`vendor answered ${response.status}`);
  error.permanent = response.status >= 400 && response.status < 500 && response.status !== 429;
  throw error;
}
