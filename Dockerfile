
# --------------------------------------------------
# Stage 1: Build
# --------------------------------------------------
FROM node:22-bookworm-slim AS builder

WORKDIR /app

# Install dependencies
COPY package*.json ./
COPY tsconfig.json ./

RUN npm ci

# Copy source and compile
COPY src/ ./src/

RUN npm run build


# --------------------------------------------------
# Stage 2: Runtime
# --------------------------------------------------
FROM node:22-bookworm-slim AS runtime

ENV NODE_ENV=production
ENV PORT=3000
ENV WORKSPACE=/workspace

WORKDIR /app

# Install production dependencies only
COPY package*.json ./

RUN npm ci --omit=dev

# Copy compiled application
COPY --from=builder /app/dist ./dist

# Create writable workspace
RUN mkdir -p /workspace \
    && chown -R node:node /app /workspace

USER node

EXPOSE 3000

CMD ["node", "dist/server.js"]

