ARG NODE_IMAGE=docker.io/library/node:24-alpine
ARG BCI_IMAGE=registry.suse.com/bci/bci-base:16.0

FROM --platform=$BUILDPLATFORM ${NODE_IMAGE} AS builder
RUN apk add --no-cache make git bash
ARG PKG
ARG TAG
RUN git clone --depth=1 https://${PKG}.git /src
WORKDIR /src
RUN git fetch --all --tags --prune && git checkout tags/${TAG} -b ${TAG}
ARG TARGETARCH
RUN npm --target_arch=${TARGETARCH:-amd64} install && npm run postinstall
ENV NODE_ENV=production
RUN npm run build

# Static assets served by nginx from a minimal SLE BCI base image.
FROM ${BCI_IMAGE} AS hardened-cilium-hubble-ui
LABEL org.opencontainers.image.description="Cilium Hubble UI (frontend)"
RUN zypper --non-interactive install -y nginx && \
    zypper --non-interactive clean -a
COPY --from=builder /src/server/public /app
COPY nginx.conf /etc/nginx/nginx.conf
EXPOSE 8081
ENTRYPOINT ["nginx", "-g", "daemon off;"]
