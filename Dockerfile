# syntax=docker/dockerfile:1@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183
FROM node:26-alpine@sha256:454d0b047f8c94058fee4e5c4c05c6ff84eb61989321c334cbb6f343f295a9eb AS build-base

ENV HUSKY=0
RUN npm install --global pnpm@12.28.0 \
    && printf '%s\n' '//npm.pkg.github.com/:_authToken=${NODE_AUTH_TOKEN}' > /etc/nyte-pnpm-auth.npmrc

FROM build-base AS server-build
WORKDIR /src/nyte-server
COPY components/nyte-server/package.json components/nyte-server/pnpm-lock.yaml components/nyte-server/pnpm-workspace.yaml components/nyte-server/.npmrc ./
RUN --mount=type=secret,id=npm_token,env=NODE_AUTH_TOKEN,required=true \
    pnpm --npmrc-auth-file /etc/nyte-pnpm-auth.npmrc install --frozen-lockfile
COPY components/nyte-server/ ./
RUN pnpm run build

FROM build-base AS server-deps
WORKDIR /src/nyte-server
COPY components/nyte-server/package.json components/nyte-server/pnpm-lock.yaml components/nyte-server/pnpm-workspace.yaml components/nyte-server/.npmrc ./
RUN --mount=type=secret,id=npm_token,env=NODE_AUTH_TOKEN,required=true \
    pnpm --npmrc-auth-file /etc/nyte-pnpm-auth.npmrc install --frozen-lockfile --prod --ignore-scripts

FROM build-base AS web-build
WORKDIR /src/nyte-web
COPY components/nyte-web/package.json components/nyte-web/pnpm-lock.yaml components/nyte-web/pnpm-workspace.yaml components/nyte-web/.npmrc ./
RUN --mount=type=secret,id=npm_token,env=NODE_AUTH_TOKEN,required=true \
    pnpm --npmrc-auth-file /etc/nyte-pnpm-auth.npmrc install --frozen-lockfile
COPY components/nyte-web/ ./
RUN pnpm exec vite build

FROM node:26-alpine@sha256:454d0b047f8c94058fee4e5c4c05c6ff84eb61989321c334cbb6f343f295a9eb AS server-runtime
ENV NODE_ENV=production HOST=0.0.0.0 PORT=52470 NYTE_DATA_DIR=/data
WORKDIR /app
COPY --from=server-deps --chown=node:node /src/nyte-server/node_modules ./server/node_modules
COPY --from=server-build --chown=node:node /src/nyte-server/dist ./server/dist
COPY --from=server-build --chown=node:node /src/nyte-server/package.json ./server/package.json
RUN mkdir -p /data && chown node:node /data
USER node
VOLUME /data
EXPOSE 52470
HEALTHCHECK CMD ["node", "-e", "fetch('http://127.0.0.1:' + process.env.PORT + '/health/live').then(r => { if (!r.ok) process.exitCode = 1 }).catch(() => { process.exitCode = 1 })"]

FROM server-runtime AS nyte-server
CMD ["node", "server/dist/main.js"]

FROM nginx:stable-alpine@sha256:f0727776f9401cbf050049551a438f4a5343b007220b14c9432af54a0bb9a849 AS nyte-web
ENV NYTE_SERVER_URL=http://nyte-server:52470
COPY packaging/web.conf.template /etc/nginx/templates/default.conf.template
COPY --from=web-build /src/nyte-web/dist/ /usr/share/nginx/html/
EXPOSE 52471

FROM server-runtime AS nyte
COPY --chown=node:node packaging/combined.mjs ./server/combined.mjs
COPY --from=web-build --chown=node:node /src/nyte-web/dist/ ./web/
CMD ["node", "server/combined.mjs"]
