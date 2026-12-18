import assert from 'node:assert/strict';

export const statusPaths = ['/api/health', '/api/ready', '/api/test'];

export function checkStatus(path, body, revision) {
  assert.equal(body.status, 'ok', path);
  if (path === '/api/test' && revision !== undefined) {
    assert.match(revision, /^[a-f0-9]{40}$/);
    assert.equal(body.revision, revision, 'Unexpected deployed revision');
  }
}

export function checkSwagger(html, title) {
  assert.ok(html.includes(`class="title">${title}<`), 'Wrong Swagger title');
  const paths = new Set(
    Array.from(html.matchAll(/data-path="([^"]+)"/g), (match) => match[1]),
  );
  for (const path of statusPaths) {
    assert.ok(paths.has(path), 'Swagger did not render ' + path);
  }
}
