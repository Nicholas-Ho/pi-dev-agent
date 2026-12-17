# --------------------------------------------------
# Stage 1: Build
# --------------------------------------------------
FROM node:22-bookworm-slim AS builder

ARG TARGETARCH

WORKDIR /app

# Download AWS IAM Roles Anywhere credential helper
ARG AWS_SIGNING_HELPER_VERSION=1.8.7

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
    && case "${TARGETARCH}" in \
        amd64) \
            ARCH="X86_64" \
            SHA256="f11193c03ec71aec6f0f7523b734ba8d439f7c85dc09fa77011ea5e67ae33061" \
            ;; \
        arm64) \
            ARCH="Aarch64" \
            SHA256="d2af61935d63be1b3d1d5cb17421b5d7e8ae4d40de01a257620846272cfb6bad" \
            ;; \
        *) \
            echo "Unsupported architecture: ${TARGETARCH}" \
            && exit 1 \
            ;; \
    esac \
    && curl -fsSL \
       "https://rolesanywhere.amazonaws.com/releases/${AWS_SIGNING_HELPER_VERSION}/${ARCH}/Linux/Amzn2023/aws_signing_helper" \
       -o /usr/local/bin/aws_signing_helper \
    && echo "${SHA256}  /usr/local/bin/aws_signing_helper" | sha256sum -c - \
    && chmod 755 /usr/local/bin/aws_signing_helper \
    && rm -rf /var/lib/apt/lists/*

# Install application dependencies
COPY package*.json ./
COPY tsconfig.json ./

RUN npm ci

# Copy application source and compile
COPY src/ ./src/

RUN npm run build


# --------------------------------------------------
# Stage 2: Runtime
# --------------------------------------------------
FROM node:22-bookworm-slim AS runtime

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates \
    && update-ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Install production dependencies
COPY package*.json ./

RUN npm ci --omit=dev

# Copy AWS signing helper from builder
COPY --from=builder /usr/local/bin/aws_signing_helper \
    /usr/local/bin/aws_signing_helper

# Copy compiled application
COPY --from=builder /app/dist ./dist

# Create writable workspace
RUN mkdir -p /workspace \
    && chown -R node:node /app /workspace

USER node

EXPOSE 3000

CMD ["node", "dist/server.js"]
