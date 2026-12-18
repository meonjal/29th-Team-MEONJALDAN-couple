import assert from 'node:assert/strict';

const service = process.argv[2];
assert.ok(
  ['user-api', 'admin-api'].includes(service),
  'Specify user-api or admin-api',
);
const base = 'https://couple-' + service + '.meonjaldan.workers.dev';
async function check(path, status = 200, method = 'GET') {
  const response = await fetch(base + path, {
    method,
    redirect: 'manual',
    signal: AbortSignal.timeout(15000),
  });
  assert.equal(response.status, status, method + ' ' + path);
  if (status === 200)
    assert.equal(response.headers.get('x-couple-service'), service, path);
  console.log(service, method, path, status);
  return response;
}

for (const path of [
  '/api/health',
  '/api/ready',
  '/api/test',
  '/docs',
  '/docs/',
  '/docs-yaml',
  '/docs/swagger-ui-init.js',
  '/docs/swagger-ui-bundle.js',
  '/docs/swagger-ui-standalone-preset.js',
  '/docs/swagger-ui.css',
]) {
  const response = await check(path);
  await response.body.cancel();
}
const spec = await (await check('/docs-json')).json();
assert.equal(
  spec.info.title,
  service === 'admin-api' ? 'Couple Admin API' : 'Couple API',
);
await check('/api/admin', 404);
await check('/docs/private', 404);
if (service === 'admin-api') {
  await check('/api/users', 404);
  await check('/api/test', 404, 'POST');
}
