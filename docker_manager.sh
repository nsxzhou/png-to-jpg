#!/bin/bash

# Docker 镜像发布脚本 (PNG to JPG)
# 用法: ./docker_manager.sh publish [选项]
# 选项: --platform=amd64|arm64|auto, --retry=N

set -e

# 配置变量
IMAGE_NAME="png-to-jpg"
GITHUB_USERNAME="nsxzhou"
REPO_NAME="png-to-jpg"
GHCR_IMAGE="ghcr.io/${GITHUB_USERNAME}/${REPO_NAME}"

# 默认参数
PLATFORM="auto"
RETRY_COUNT=3
COMMAND=""

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 打印带颜色的消息
print_message() {
    local color=$1
    local message=$2
    echo -e "${color}${message}${NC}"
}

# 显示帮助信息
show_help() {
    echo "Docker 镜像发布脚本 (PNG to JPG)"
    echo ""
    echo "用法: $0 publish [选项]"
    echo ""
    echo "命令:"
    echo "  publish   构建并发布镜像到GitHub Container Registry"
    echo "  help      显示此帮助信息"
    echo ""
    echo "选项:"
    echo "  --platform=PLATFORM    指定构建平台 (amd64|arm64|auto，默认: auto)"
    echo "  --retry=N              重试次数 (默认: 3)"
    echo ""
    echo "示例:"
    echo "  $0 publish                        # 自动选择平台并发布"
    echo "  $0 publish --platform=amd64      # 发布AMD64架构"
    echo "  $0 publish --retry=5             # 失败时重试5次"
    echo ""
    echo "环境要求:"
    echo "  需要设置 GITHUB_TOKEN 环境变量"
    echo "  权限: write:packages, read:packages"
}

# 检查Docker是否运行
check_docker() {
    if ! docker info > /dev/null 2>&1; then
        print_message $RED "❌ 错误: Docker未运行，请先启动Docker"
        exit 1
    fi
}

# 初始化buildx
init_buildx() {
    print_message $BLUE "📋 检查 Docker buildx 支持..."
    docker buildx inspect --bootstrap >/dev/null 2>&1 || {
        print_message $YELLOW "⚠️  初始化 buildx..."
        docker buildx create --use --name multiarch-builder --driver docker-container >/dev/null 2>&1 || true
        docker buildx inspect --bootstrap >/dev/null 2>&1
    }
}

# 确定构建平台
determine_platform() {
    if [ "$PLATFORM" = "auto" ]; then
        local arch=$(uname -m)
        if [ "$arch" = "arm64" ] || [ "$arch" = "aarch64" ]; then
            PLATFORM="amd64"  # 发布时强制使用amd64
            print_message $YELLOW "📋 发布模式：自动选择 linux/amd64 平台"
        else
            PLATFORM="amd64"
            print_message $BLUE "📋 使用 linux/amd64 平台"
        fi
    else
        print_message $BLUE "📋 使用指定平台: linux/$PLATFORM"
    fi
}

# 构建镜像
build_image() {
    determine_platform
    
    local build_cmd
    local platform_arg="linux/$PLATFORM"
    
    # 发布模式使用buildx
    init_buildx
    print_message $BLUE "🏗️ 使用buildx构建 $platform_arg 架构镜像..."
    build_cmd="docker buildx build --platform $platform_arg --load -t $IMAGE_NAME ."
    
    # 重试构建机制
    for i in $(seq 1 $RETRY_COUNT); do
        print_message $BLUE "第 $i 次尝试构建..."
        
        if eval $build_cmd; then
            print_message $GREEN "✅ 镜像构建成功！"
            
            # 验证镜像架构
            local arch=$(docker image inspect $IMAGE_NAME --format='{{.Architecture}}' 2>/dev/null || echo "unknown")
            print_message $BLUE "📋 镜像架构: $arch"
            
            return 0
        else
            if [ $i -eq $RETRY_COUNT ]; then
                print_message $RED "❌ 镜像构建失败"
                print_message $YELLOW "⚠️  解决方案："
                print_message $YELLOW "1. 检查网络连接"
                print_message $YELLOW "2. 重启 Docker Desktop"
                print_message $YELLOW "3. 使用 VPN 或代理"
                return 1
            else
                print_message $YELLOW "第 $i 次尝试失败，等待 5 秒后重试..."
                sleep 5
            fi
        fi
    done
}


# 发布镜像
publish_image() {
    print_message $BLUE "🚀 发布镜像到 GitHub Container Registry"
    
    # 检查环境变量
    if [ -z "$GITHUB_TOKEN" ]; then
        print_message $RED "❌ 错误: 请先设置 GITHUB_TOKEN 环境变量"
        echo ""
        echo "步骤："
        echo "1. 访问: https://github.com/settings/personal-access-tokens/new"
        echo "2. 创建token，权限选择: write:packages, read:packages"
        echo "3. 运行: export GITHUB_TOKEN=your_token_here"
        echo "4. 再次运行此脚本"
        exit 1
    fi
    
    # 构建AMD64镜像
    PLATFORM="amd64"
    if ! build_image; then
        exit 1
    fi
    
    local version=$(date +%Y%m%d-%H%M%S)
    
    print_message $BLUE "🏷️ 镜像信息："
    print_message $BLUE "  本地镜像: $IMAGE_NAME"
    print_message $BLUE "  目标地址: $GHCR_IMAGE:latest"
    print_message $BLUE "  版本标签: $GHCR_IMAGE:$version"
    
    # 登录到GHCR
    print_message $BLUE "🔐 登录到 GitHub Container Registry..."
    echo $GITHUB_TOKEN | docker login ghcr.io -u $GITHUB_USERNAME --password-stdin
    
    # 打标签
    print_message $BLUE "🏷️ 为镜像打标签..."
    docker tag $IMAGE_NAME $GHCR_IMAGE:latest
    docker tag $IMAGE_NAME $GHCR_IMAGE:$version
    
    # 推送镜像
    print_message $BLUE "⬆️ 推送镜像..."
    docker push $GHCR_IMAGE:latest
    docker push $GHCR_IMAGE:$version
    
    print_message $GREEN "✅ 发布成功！"
    print_message $BLUE "📱 GitHub包页面: https://github.com/$GITHUB_USERNAME/$REPO_NAME/pkgs/container/$REPO_NAME"
    print_message $BLUE "🔽 拉取命令:"
    print_message $BLUE "   docker pull $GHCR_IMAGE:latest"
    print_message $BLUE "   docker pull $GHCR_IMAGE:$version"
}

# 解析命令行参数
parse_args() {
    COMMAND=$1
    shift

    while [[ $# -gt 0 ]]; do
        case $1 in
            --platform=*)
                PLATFORM="${1#*=}"
                shift
                ;;
            --retry=*)
                RETRY_COUNT="${1#*=}"
                shift
                ;;
            *)
                print_message $RED "❌ 未知选项: $1"
                show_help
                exit 1
                ;;
        esac
    done
}

# 主函数
main() {
    if [ $# -eq 0 ]; then
        show_help
        exit 1
    fi

    parse_args "$@"
    check_docker

    case $COMMAND in
        publish)
            publish_image
            ;;
        help|--help|-h)
            show_help
            ;;
        *)
            print_message $RED "❌ 未知命令: $COMMAND"
            show_help
            exit 1
            ;;
    esac
}

# 执行主函数
main "$@"