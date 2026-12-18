import assert from 'node:assert/strict';

import { execFileSync } from 'node:child_process';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { checkStatus, checkSwagger, statusPaths } from './worker-checks.mjs';

const [, , service, revision] = process.argv;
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

for (const path of statusPaths) {
  checkStatus(path, await (await check(path)).json(), revision);
}
for (const path of [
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

if (revision !== undefined) {
  const profile = mkdtempSync(join(tmpdir(), 'couple-chrome-'));
  try {
    const html = execFileSync(
      process.env.CHROME_BIN || 'google-chrome',
      [
        '--headless',
        '--no-first-run',
        '--disable-dev-shm-usage',
        '--user-data-dir=' + profile,
        '--dump-dom',
        base + '/docs',
      ],
      { encoding: 'utf8', timeout: 45000, maxBuffer: 16 * 1024 * 1024 },
    );
    checkSwagger(html, spec.info.title);
    console.log(service, revision, 'Swagger UI rendered');
  } finally {
    rmSync(profile, { recursive: true, force: true, maxRetries: 3 });
  }
}
