# ---- server deps ----
# Node 20 est EOL (avril 2026) : passage à Node 22 LTS sur Alpine 3.24 (supportée).
FROM node:22-alpine3.24 AS deps

WORKDIR /app/server

# Installation reproductible à partir du lockfile (versions corrigées des CVE)
COPY server/package.json server/package-lock.json ./
RUN npm ci --omit=dev --no-audit --no-fund

# ---- runtime ----
FROM node:22-alpine3.24

# Correctifs de sécurité des paquets OS (busybox, openssl, musl, zlib...)
# + suppression de npm/npx/corepack, inutiles à l'exécution et porteurs de CVE
# (tar, cross-spawn, glob, minimatch, sigstore, pacote...)
RUN apk upgrade --no-cache \
 && rm -rf /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/corepack \
           /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack \
           /root/.npm /tmp/*

WORKDIR /app

COPY --from=deps /app/server/node_modules ./server/node_modules

# Copy the rest of the site
COPY index.html robots.txt sitemap.xml ./
COPY assets/ ./assets/
COPY css/    ./css/
COPY js/     ./js/
COPY admin/  ./admin/
COPY server/ ./server/

# Data and uploads live in volumes
RUN mkdir -p /app/server/data /app/assets/uploads \
 && chown -R node:node /app

USER node

ENV NODE_ENV=production
ENV PORT=3000

EXPOSE 3000

HEALTHCHECK --interval=30s --timeout=3s --start-period=10s \
  CMD wget -qO- http://localhost:3000/ >/dev/null 2>&1 || exit 1

CMD ["node", "server/server.js"]
