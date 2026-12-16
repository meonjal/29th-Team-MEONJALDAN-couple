export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (
      !/^\/api(?:\/|$)/.test(url.pathname) ||
      /^\/api\/admin(?:\/|$)/i.test(url.pathname)
    ) {
      return new Response('Not found', { status: 404 });
    }
    url.protocol = 'http:';
    const upstream = new Request(url, request);
    upstream.headers.delete('X-Admin-Api-Key');
    return env.COUPLE_USER_API.fetch(upstream, { redirect: 'manual' });
  },
};
