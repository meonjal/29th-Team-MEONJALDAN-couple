FROM node:24-bookworm-slim AS production-deps
WORKDIR /workspace
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
COPY apps/backend/package.json apps/backend/
# 루트의 Expo 의존성을 제외하고 지정된 pnpm 버전으로 백엔드만 설치한다.
RUN manager=$(node -p "require('./package.json').packageManager") && rm package.json && corepack "$manager" --filter @couple/backend install --prod --frozen-lockfile --ignore-scripts
FROM node:24-bookworm-slim AS backend
WORKDIR /workspace
COPY --from=production-deps /workspace/node_modules ./node_modules
COPY --from=production-deps /workspace/apps/backend/node_modules ./apps/backend/node_modules
WORKDIR /workspace/apps/backend
ARG API_TARGET=user-api
COPY apps/backend/dist/${API_TARGET}/main.js ./
COPY apps/backend/db ./db
ARG BUILD_REVISION=local
ENV NODE_ENV=production BUILD_REVISION=$BUILD_REVISION
USER node
CMD ["node", "main.js"]
