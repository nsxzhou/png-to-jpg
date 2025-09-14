# 单阶段构建 Dockerfile for PNG to JPG 转换工具

# 构建 Go 应用
FROM golang:1.24-alpine AS go-builder

WORKDIR /app

# 复制 Go 模块文件
COPY backend/go.mod backend/go.sum ./
RUN go mod download

# 复制 Go 源码和已编译的前端资源
COPY backend/ ./

# 构建 Go 应用
RUN CGO_ENABLED=0 GOOS=linux go build -a -installsuffix cgo -o main .

# 运行时镜像
FROM alpine:latest

# 安装 ca-certificates for HTTPS 请求
RUN apk --no-cache add ca-certificates tzdata

WORKDIR /app

# 创建非 root 用户
RUN addgroup -g 1001 -S appgroup && \
    adduser -S appuser -u 1001 -G appgroup

# 从构建阶段复制二进制文件和前端资源
COPY --from=go-builder /app/main .
COPY --from=go-builder /app/frontend/dist ./frontend/dist

# 更改文件所有权
RUN chown -R appuser:appgroup /app

# 切换到非 root 用户
USER appuser

# 暴露端口
EXPOSE 8080

# 健康检查
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget --quiet --tries=1 --spider http://localhost:8080/ || exit 1

# 启动应用
CMD ["./main"]