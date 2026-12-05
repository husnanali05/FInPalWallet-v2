# Stage 1: Build Flutter Web
FROM ghcr.io/cirruslabs/flutter:stable AS build-env

WORKDIR /app

COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get

COPY lib/ ./lib/
COPY web/ ./web/
COPY analysis_options.yaml ./
RUN flutter build web --release --no-tree-shake-icons

# Stage 2: Build Node.js Backend
FROM node:22-alpine AS backend-env

WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci

COPY tsconfig.json server.ts ./
COPY api/ ./api/
RUN npm run typecheck && npm run build

# Stage 3: Production Runtime
FROM node:22-alpine

WORKDIR /app

COPY --from=backend-env /app/dist ./dist
COPY --from=backend-env /app/package.json ./package.json
COPY --from=backend-env /app/node_modules ./node_modules
COPY --from=build-env /app/build/web ./build/web

ENV NODE_ENV=production
ENV PORT=3000
EXPOSE 3000

CMD ["npm", "run", "start"]
