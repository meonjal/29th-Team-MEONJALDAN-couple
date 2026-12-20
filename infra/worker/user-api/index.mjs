import { forward } from '../upstream.mjs';

export default {
  fetch(request, env) {
    return forward(
      request,
      env.COUPLE_USER_API,
      (path) =>
        /^\/api(?:\/|$)/.test(path) && !/^\/api\/admin(?:\/|$)/i.test(path),
    );
  },
};
