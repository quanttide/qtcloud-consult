# 构建阶段：只产出一个静态二进制
FROM golang:1.26-alpine AS build

# go.mod 有非标准库依赖（aliyun-oss-go-sdk）：GOPROXY 走国内代理，
# GOPRIVATE 兜住 quanttide 私有模块，git 给 direct 兜底用。
ENV GOPROXY=https://goproxy.cn,direct \
    GOPRIVATE=github.com/quanttide/* \
    CGO_ENABLED=0

RUN apk add --no-cache git

WORKDIR /src

# 先只拷依赖清单，层缓存住 go mod download
COPY go.mod go.sum ./
RUN go mod download

COPY . .
RUN go build -trimpath -ldflags="-s -w" \
    -o /out/qtcloud-consult-provider ./cmd/server

# 运行阶段：alpine 3.20，非 root
FROM alpine:3.20

# ca-certificates 给 OSS 的 HTTPS 用，tzdata 给时间戳用
RUN apk add --no-cache ca-certificates tzdata \
    && addgroup -S app \
    && adduser -S -G app -h /home/app app

COPY --from=build /out/qtcloud-consult-provider /usr/local/bin/qtcloud-consult-provider

WORKDIR /home/app
USER app

EXPOSE 8080

ENTRYPOINT ["qtcloud-consult-provider"]
