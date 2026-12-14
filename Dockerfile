FROM --platform=$BUILDPLATFORM golang:1.25-alpine3.21 AS builder
ARG TARGETOS
ARG TARGETARCH
WORKDIR /app
COPY . .
RUN CGO_ENABLED=0 GOOS=${TARGETOS} GOARCH=${TARGETARCH} go build -o /app/fsb -ldflags="-w -s" ./cmd/fsb

FROM scratch
COPY --from=builder /app/fsb /app/fsb
# 工作目录即持久化目录：fsb.session、sessions/、logs/、可选的 fsb.env 都放这里
WORKDIR /data
VOLUME ["/data"]
EXPOSE 8080
ENTRYPOINT ["/app/fsb", "run"]
