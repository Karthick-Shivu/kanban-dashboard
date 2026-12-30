
# ==========================================
# Stage 1: Build React application
# ==========================================
FROM node:24-alpine AS builder

WORKDIR /app

# Copy dependency manifests
COPY package.json package-lock.json ./

# Install dependencies
RUN npm ci

# Copy application source
COPY . .

# Generate production build
RUN npm run build


# ==========================================
# Stage 2: Production Nginx runtime
# ==========================================
FROM nginxinc/nginx-unprivileged:alpine AS production

# Copy production build files
COPY --from=builder /app/dist /usr/share/nginx/html

# Configure Nginx
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Application port
EXPOSE 8080

# Container health check
HEALTHCHECK --interval=30s \
            --timeout=5s \
            --start-period=10s \
            --retries=3 \
    CMD wget -q -O /dev/null http://127.0.0.1:8080/health || exit 1

# Start Nginx
CMD ["nginx", "-g", "daemon off;"]
