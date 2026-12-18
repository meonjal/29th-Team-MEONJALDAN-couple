const docs =
  /^\/docs(?:-json|-yaml|\/?|\/(?:swagger-ui(?:-bundle|-standalone-preset|-init)\.js|swagger-ui\.css|favicon-(?:16x16|32x32)\.png))$/;

export function forward(request, service, allowApi) {
  const url = new URL(request.url);
  const read = ['GET', 'HEAD'].includes(request.method);
  if (!(read && docs.test(url.pathname)) && !allowApi(url.pathname, read)) {
    return new Response('Not found', { status: 404 });
  }
  url.protocol = 'http:';
  const upstream = new Request(url, request);
  upstream.headers.delete('X-Admin-Api-Key');
  return service.fetch(upstream, { redirect: 'manual' });
}
