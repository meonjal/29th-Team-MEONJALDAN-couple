import { userApi } from './app/user-api.module';
import { bootstrap } from './app/bootstrap';

void bootstrap(
  userApi(
    !process.env.OPENAPI_OUTPUT &&
      process.env.NODE_ENV === 'development' &&
      process.env.ENABLE_SAMPLE_API === 'true',
  ),
);
