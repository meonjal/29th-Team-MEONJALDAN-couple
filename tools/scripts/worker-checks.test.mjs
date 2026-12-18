import assert from 'node:assert/strict';
import test from 'node:test';
import { checkStatus, checkSwagger } from './worker-checks.mjs';

test('rejects unhealthy, stale or missing deployment revisions', () => {
  const sha = 'a'.repeat(40);
  const body = { status: 'ok', revision: sha };
  checkStatus('/api/test', body, sha);
  assert.throws(() => checkStatus('/api/ready', { status: 'error' }, sha));
  assert.throws(() => checkStatus('/api/test', body, 'b'.repeat(40)));
  assert.throws(() => checkStatus('/api/test', { status: 'ok' }, sha));
  assert.throws(() => checkStatus('/api/test', body, ''));
});

test('requires the correct rendered Swagger title and all status routes', () => {
  const html =
    '<h1 class="title">Couple API<small></small></h1>' +
    ['/api/test', '/api/health', '/api/ready']
      .map((path) => `<span data-path="${path}"></span>`)
      .join('');
  checkSwagger(html, 'Couple API');
  assert.throws(() => checkSwagger(html, 'Couple Admin API'));
  assert.throws(() =>
    checkSwagger(html.replace('/api/test', '/api/other'), 'Couple API'),
  );
  assert.throws(() =>
    checkSwagger('<div id="swagger-ui"></div>', 'Couple API'),
  );
});
