import assert from 'node:assert/strict';
import test from 'node:test';
import worker from './index.mjs';

test('forwards user requests and strips admin credentials', async () => {
  const request = new Request('https://example.com/api/items?q=x', {
    method: 'POST',
    body: 'data',
    headers: { 'X-Admin-Api-Key': 'test', Authorization: 'Bearer test' },
  });
  const response = await worker.fetch(request, {
    COUPLE_USER_API: {
      async fetch(upstream) {
        assert.equal(upstream.url, 'http://example.com/api/items?q=x');
        assert.equal(upstream.headers.get('authorization'), 'Bearer test');
        assert.equal(upstream.headers.has('x-admin-api-key'), false);
        assert.equal(await upstream.text(), 'data');
        return new Response('ok');
      },
    },
  });
  assert.equal(await response.text(), 'ok');
});

test('does not forward admin or non-API requests', async () => {
  for (const path of [
    '/docs',
    '/api/admin',
    '/api/Admin/users',
    '/api-other',
  ]) {
    assert.equal(
      (await worker.fetch(new Request('https://example.com' + path), {}))
        .status,
      404,
    );
  }
});
