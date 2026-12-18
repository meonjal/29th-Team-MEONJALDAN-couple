import admin from './admin-api/index.mjs';
import assert from 'node:assert/strict';
import test from 'node:test';
import worker from './user-api/index.mjs';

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
    '/docs/private',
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

function testDocs(worker, binding) {
  test(binding + ' serves Swagger with its own binding', async () => {
    const env = {
      [binding]: {
        fetch(request, options) {
          assert.equal(options.redirect, 'manual');
          return new Response(binding);
        },
      },
    };
    for (const path of [
      '/docs',
      '/docs/',
      '/docs-json',
      '/docs-yaml',
      '/docs/swagger-ui-init.js',
      '/docs/swagger-ui.css',
      '/docs/favicon-32x32.png',
    ]) {
      const request = new Request('https://example.com' + path);
      assert.equal(await (await worker.fetch(request, env)).text(), binding);
    }
    for (const path of ['/docs', '/docs-json', '/docs-yaml']) {
      const request = new Request('https://example.com' + path, {
        method: 'POST',
      });
      assert.equal((await worker.fetch(request, env)).status, 404);
    }
  });
}

testDocs(worker, 'COUPLE_USER_API');
testDocs(admin, 'COUPLE_ADMIN_API');

test('admin forwards only read-only status calls and docs', async () => {
  const env = { COUPLE_ADMIN_API: { fetch: () => new Response('admin') } };
  for (const path of ['/api/ready', '/api/test', '/api/health']) {
    const request = new Request('https://example.com' + path);
    assert.equal(await (await admin.fetch(request, env)).text(), 'admin');
    assert.equal(
      (await admin.fetch(new Request(request, { method: 'POST' }), env)).status,
      404,
    );
  }
  for (const path of [
    '/api/admin',
    '/api/users',
    '/api/test/foo',
    '/api/health%2fusers',
    '/docs/private',
    '/docs-json/extra',
  ]) {
    assert.equal(
      (await admin.fetch(new Request('https://example.com' + path), env))
        .status,
      404,
    );
  }
});
