# Stage 1: Build Flutter Web
FROM ghcr.io/cirruslabs/flutter:stable AS build-env

WORKDIR /app

# Copy pubspec and lock files
COPY pubspec.yaml pubspec.lock ./

# Fetch dependencies
RUN flutter pub get

# Copy source code and build assets
COPY lib/ ./lib/
COPY web/ ./web/
COPY analysis_options.yaml ./

# Build release web version
RUN flutter build web --release --no-tree-shake-icons

# Stage 2: Build Node.js backend
FROM node:20-alpine AS backend-env

WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci

COPY server.ts ./
RUN npm run build

# Final Stage: Production runtime environment
FROM node:20-alpine

WORKDIR /app

# Copy dependencies and transpiled server
COPY --from=backend-env /app/dist ./dist
COPY --from=backend-env /app/package.json ./
COPY --from=backend-env /app/node_modules ./node_modules

# Copy Flutter web builds
COPY --from=build-env /app/build/web ./build/web

EXPOSE 3000

# Set environment to production
ENV NODE_ENV=production

CMD ["npm", "run", "start"]
