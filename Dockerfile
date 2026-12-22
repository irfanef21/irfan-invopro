# irfan-invopro: migrasi skema (db/schema.sql) dijalankan dulu, lalu server.
# Node 24 dipilih sendiri (bukan versi yang kebetulan dipasang Nixpacks). Image produksi tanpa devDependencies.
FROM node:24-bookworm-slim AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY . .
RUN npm run build

FROM node:24-bookworm-slim
WORKDIR /app
ENV NODE_ENV=production HOST=0.0.0.0 PORT=4321
# Seluruh isi proyek seperti di Nixpacks (skrip, migrasi, data), lalu devDependencies dibuang.
COPY --from=build --chown=node:node /app /app
RUN npm prune --omit=dev --no-audit --no-fund && npm cache clean --force
# Tidak menulis ke disk, jadi jalan sebagai user non-root.
USER node
EXPOSE 4321
HEALTHCHECK --interval=30s --timeout=10s --start-period=30s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:'+(process.env.PORT||4321)+'/',{redirect:'manual'}).then(r=>process.exit(r.status<500?0:1),()=>process.exit(1))"
CMD ["sh", "-c", "node scripts/migrate.mjs && exec node dist/server/entry.mjs"]
