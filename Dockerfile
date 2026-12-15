FROM node:24-bookworm-slim AS backend
WORKDIR /workspace
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
COPY apps/backend/package.json apps/backend/
# 루트의 Expo 의존성을 제외하고 지정된 pnpm 버전으로 백엔드만 설치한다.
RUN manager=$(node -p "require('./package.json').packageManager") && rm package.json && corepack "$manager" --filter @couple/backend install --prod --frozen-lockfile --ignore-scripts
WORKDIR /workspace/apps/backend
COPY apps/backend/dist/main.js ./
COPY apps/backend/db ./db
ENV NODE_ENV=production
USER node
CMD ["node", "main.js"]
