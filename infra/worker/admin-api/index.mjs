import { forward } from '../upstream.mjs';

const statusPaths = new Set(['/api/health', '/api/ready', '/api/test']);

export default {
  fetch(request, env) {
    return forward(
      request,
      env.COUPLE_ADMIN_API,
      (path, read) => read && statusPaths.has(path),
    );
  },
};
