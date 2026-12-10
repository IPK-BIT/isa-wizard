# Container image of the standalone ISA Wizard site: the same files as the GitHub Pages
# demo (.github/workflows/gh-pages.yml), served by nginx as a non-root user.
# Build: docker build -t isa-wizard .   Run: docker run -p 8080:8080 isa-wizard

FROM node:22-alpine AS build
WORKDIR /app
RUN corepack enable && corepack prepare pnpm@11 --activate
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
RUN pnpm install --frozen-lockfile
COPY . .
RUN pnpm build \
 && mkdir -p /site \
 && cp -r dist/. /site/ \
 && rm -f /site/widget.d.ts \
 && cp demo/index.html /site/ \
 && cp public/nested-config.json public/favicon.png /site/

FROM nginxinc/nginx-unprivileged:1.31-alpine
# nginx-unprivileged runs as UID 101 and keeps its pid and temp files in /tmp, so the
# root filesystem can be read-only with an emptyDir (or tmpfs) on /tmp.
COPY deploy/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /site /usr/share/nginx/html
ARG VCS_REF=unknown
LABEL org.opencontainers.image.source="https://github.com/ipk-bit/isa-wizard" \
      org.opencontainers.image.description="ISA Wizard standalone site (nginx)" \
      org.opencontainers.image.revision="${VCS_REF}"
EXPOSE 8080
# Skip the entrypoint scripts: they rewrite files under /etc/nginx, which fails on a read-only root FS.
ENTRYPOINT ["nginx", "-g", "daemon off;"]
