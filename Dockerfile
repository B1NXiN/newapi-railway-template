# Builds QuantumNous/new-api from source with a blocking announcement dialog
# (overlay/notice-gate.tsx) patched into the web UI root. Bump NEWAPI_REF to upgrade.
ARG NEWAPI_REF=v1.0.0-rc.52

FROM alpine/git AS src
ARG NEWAPI_REF
RUN git clone --depth 1 --branch ${NEWAPI_REF} https://github.com/QuantumNous/new-api /src
COPY overlay/notice-gate.tsx /src/web/src/components/notice-gate.tsx
RUN cd /src/web/src/routes \
 && sed -i "s#^import { NavigationProgress } from '@/components/navigation-progress'#&\nimport { NoticeGate } from '@/components/notice-gate'#" __root.tsx \
 && sed -i "s#^      <NavigationProgress />#&\n      <NoticeGate />#" __root.tsx \
 && grep -q "<NoticeGate />" __root.tsx && grep -q "import { NoticeGate }" __root.tsx

FROM oven/bun:1.4.4 AS builder
WORKDIR /build/web
COPY --from=src /src/web/package.json /src/web/bun.lock ./
RUN bun install --frozen-lockfile
COPY --from=src /src/web ./
COPY --from=src /src/VERSION /build/VERSION
RUN DISABLE_ESLINT_PLUGIN='true' VITE_REACT_APP_VERSION=$(cat /build/VERSION) bun run build

FROM golang:1.26.10-alpine AS builder2
ENV GO111MODULE=on CGO_ENABLED=0 GOWORK=off GOEXPERIMENT=greenteagc
ARG TARGETOS
ARG TARGETARCH
ENV GOOS=${TARGETOS:-linux} GOARCH=${TARGETARCH:-amd64}
WORKDIR /build
COPY --from=src /src/go.mod /src/go.sum ./
COPY --from=src /src/relaykit/go.mod ./relaykit/go.mod
COPY --from=src /src/tokenkit/go.mod ./tokenkit/go.mod
COPY --from=src /src/pluginkit/go.mod ./pluginkit/go.mod
RUN go mod download
COPY --from=src /src .
COPY --from=builder /build/web/dist ./web/dist
RUN go build -pgo="$(go list -m -f '{{.Dir}}' github.com/MoeForge/moejs)/default.pgo" -ldflags "-s -w -X 'github.com/QuantumNous/new-api/common.Version=$(cat VERSION)'" -o new-api

FROM debian:bookworm-slim
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates tzdata libasan8 wget \
    && rm -rf /var/lib/apt/lists/* \
    && update-ca-certificates
COPY --from=builder2 /build/new-api /
COPY --from=src /src/LICENSE /src/NOTICE /src/THIRD-PARTY-LICENSES.md /licenses/
ENV PORT=3000 TZ=Asia/Shanghai
EXPOSE 3000
WORKDIR /data
ENTRYPOINT ["/new-api"]
