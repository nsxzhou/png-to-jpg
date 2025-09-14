# PNG to JPG Converter

这是一个使用 Go 语言和 React 构建的简单工具，可以将 PNG 格式的图片转换为 JPG 格式。

## 项目结构

```
.
├── backend/          # Go后端服务
│   ├── go.mod
│   ├── go.sum
│   └── main.go
└── frontend/         # React前端应用
    ├── src/
    ├── package.json
    └── vite.config.js
```

## 功能特点

- 简洁的 Web 界面
- 支持单个或批量 PNG 到 JPG 格式转换
- 支持拖拽上传
- 转换后自动下载

## 技术栈

- 后端：Go + Gin 框架
- 前端：React + Vite

## 快速开始

### 后端服务

1. 进入后端目录：

   ```bash
   cd backend
   ```

2. 安装依赖：

   ```bash
   go mod tidy
   ```

3. 运行服务：

   ```bash
   go run main.go
   ```

   服务将在 `http://localhost:8080` 启动。

### 前端应用

1. 进入前端目录：

   ```bash
   cd frontend
   ```

2. 安装依赖：

   ```bash
   npm install
   ```

3. 构建项目：
   ```bash
   npm run build
   ```

## 使用方法

1. 启动后端服务
2. 在浏览器中访问 `http://localhost:8080`
3. 点击选择文件按钮或拖拽 PNG 文件到指定区域
4. 选择一个或多个 PNG 格式的图片
5. 点击"Convert to JPG"按钮
6. 转换完成后会自动下载：
   - 单个文件：直接下载 JPG 格式图片
   - 多个文件：打包成 ZIP 文件下载

## API 接口

### PNG 转 JPG

- **URL**: `/api/convert`
- **方法**: `POST`
- **参数**: `images` (文件数组)
- **响应**:
  - 单个文件：转换后的 JPG 图片文件
  - 多个文件：包含所有转换后 JPG 图片的 ZIP 文件

## 部署

要部署此应用，您需要：

1. 构建前端项目
2. 将构建后的文件放在后端的 `frontend/dist` 目录下
3. 部署 Go 后端服务

## 许可证

MIT
