# --------------------------------------------------
# Stage 1: Build React application
# --------------------------------------------------
FROM node:24-alpine AS builder

WORKDIR /app

# Copy dependency manifests first for better build caching
COPY package.json package-lock.json ./

# Install all dependencies required for the build
# Vite and other build tools may be in devDependencies
RUN npm ci

# Copy application source
COPY . .

# Build optimized production assets
RUN npm run build


# --------------------------------------------------
# Stage 2: Nginx production runtime
# --------------------------------------------------
FROM nginx:stable-alpine AS runtime

# Remove default Nginx website configuration
RUN rm -f /etc/nginx/conf.d/default.conf

# Add production Nginx configuration
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Copy only compiled frontend assets
COPY --from=builder /app/dist /usr/share/nginx/html

EXPOSE 80

# Nginx health check
HEALTHCHECK --interval=30s \
    --timeout=3s \
    --start-period=5s \
    --retries=3 \
    CMD wget --quiet --tries=1 --spider http://127.0.0.1/health || exit 1

CMD ["nginx", "-g", "daemon off;"]
