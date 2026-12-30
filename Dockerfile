
# ==========================================
# Stage 1: Build React application
# ==========================================
FROM node:24-alpine AS builder

WORKDIR /app

# Limit Node.js memory usage
ENV NODE_OPTIONS="--max-old-space-size=384"

# Copy dependency manifests
COPY package.json package-lock.json ./

# Install dependencies
RUN npm ci --no-audit --no-fund

# Copy application source
COPY . .

# Generate production build
RUN npm run build

# ==========================================
# Stage 2: Production Nginx runtime
# ==========================================
FROM nginxinc/nginx-unprivileged:alpine AS production

COPY --from=builder /app/dist /usr/share/nginx/html

COPY nginx.conf /etc/nginx/conf.d/default.conf

EXPOSE 8080

HEALTHCHECK --interval=30s \
            --timeout=5s \
            --start-period=10s \
            --retries=3 \
    CMD wget -q -O /dev/null http://127.0.0.1:8080/health || exit 1

CMD ["nginx", "-g", "daemon off;"]
