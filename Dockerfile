# Pinned by digest (Dependabot moves it): a tag can be re-pointed under us.
FROM node:24.23.0-alpine3.25@sha256:c20202e30389495313c0525dea9595a486ff2b09dda6bdf40bf95706e2498a54 AS base

WORKDIR /app

RUN addgroup -S xwall && adduser -S xwall -G xwall

# Install dependencies first (cached layer). No production dependency needs an
# install script, so skip them to shrink the supply-chain attack surface.
COPY package*.json ./
# Then no package managers at runtime: the app runs `node server.js`, while npm (with its own
# copies of tar, cross-spawn...), npx, corepack and yarn only add vulnerabilities and tools for an
# intruder. apk upgrade: security fixes released since the base image was built.
RUN npm ci --omit=dev --ignore-scripts && npm cache clean --force \
 && apk upgrade --no-cache \
 && rm -rf /root/.npm /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/corepack /opt/yarn-* \
           /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack /usr/local/bin/yarn /usr/local/bin/yarnpkg

# App source stays owned by root: the runtime user can read but not modify it.
COPY . .
USER xwall

EXPOSE 3000

ENV NODE_ENV=production

HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
    CMD node -e "fetch('http://127.0.0.1:3000/ping').then((res) => process.exit(res.ok ? 0 : 1)).catch(() => process.exit(1))"

CMD ["node", "server.js"]
