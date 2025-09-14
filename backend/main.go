package main

import (
	"archive/zip"
	"bytes"
	"fmt"
	"image/jpeg"
	"image/png"
	"net/http"
	"os"

	"github.com/gin-gonic/gin"
)

func main() {
	r := gin.Default()

	// 设置静态文件服务，用于提供前端页面
	r.Static("/assets", "./frontend/dist/assets")
	r.StaticFile("/vite.svg", "./frontend/dist/vite.svg")

	// PNG转JPG的API端点 - 支持单个和批量转换
	r.POST("/api/convert", convertPNGToJPG)

	// 前端页面路由
	r.GET("/", func(c *gin.Context) {
		c.File("./frontend/dist/index.html")
	})

	// 启动服务器
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	fmt.Printf("Server is running on http://localhost:%s\n", port)
	r.Run(":" + port)
}

func convertPNGToJPG(c *gin.Context) {
	// 获取所有上传的文件
	form, err := c.MultipartForm()
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Failed to parse form"})
		return
	}

	files := form.File["images"]
	if len(files) == 0 {
		c.JSON(http.StatusBadRequest, gin.H{"error": "No files uploaded"})
		return
	}

	// 验证所有文件是否为PNG格式
	for _, fileHeader := range files {
		if len(fileHeader.Filename) < 4 || fileHeader.Filename[len(fileHeader.Filename)-4:] != ".png" {
			c.JSON(http.StatusBadRequest, gin.H{"error": fmt.Sprintf("File %s is not a PNG file", fileHeader.Filename)})
			return
		}
	}

	// 如果只有一个文件，直接返回转换后的JPG
	if len(files) == 1 {
		file, err := files[0].Open()
		if err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": "Failed to open file"})
			return
		}
		defer file.Close()

		// 解码PNG图像
		img, err := png.Decode(file)
		if err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": "Failed to decode PNG image"})
			return
		}

		// 将PNG转换为JPG
		buf := new(bytes.Buffer)
		err = jpeg.Encode(buf, img, &jpeg.Options{Quality: 90})
		if err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to encode JPG image"})
			return
		}

		// 设置响应头，提示浏览器下载文件
		c.Header("Content-Disposition", "attachment; filename=converted.jpg")
		c.Header("Content-Type", "image/jpeg")

		// 返回转换后的JPG图像
		c.Data(http.StatusOK, "image/jpeg", buf.Bytes())
		return
	}

	// 如果有多个文件，打包成ZIP文件返回
	buf := new(bytes.Buffer)
	zipWriter := zip.NewWriter(buf)
	defer zipWriter.Close()

	for _, fileHeader := range files {
		file, err := fileHeader.Open()
		if err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": fmt.Sprintf("Failed to open file %s", fileHeader.Filename)})
			return
		}

		// 解码PNG图像
		img, err := png.Decode(file)
		if err != nil {
			file.Close()
			c.JSON(http.StatusBadRequest, gin.H{"error": fmt.Sprintf("Failed to decode PNG image %s", fileHeader.Filename)})
			return
		}

		// 将PNG转换为JPG
		jpgBuf := new(bytes.Buffer)
		err = jpeg.Encode(jpgBuf, img, &jpeg.Options{Quality: 90})
		if err != nil {
			file.Close()
			c.JSON(http.StatusInternalServerError, gin.H{"error": fmt.Sprintf("Failed to encode JPG image %s", fileHeader.Filename)})
			return
		}
		file.Close()

		// 创建ZIP文件条目
		filename := fileHeader.Filename[:len(fileHeader.Filename)-4] + ".jpg"
		zipFile, err := zipWriter.Create(filename)
		if err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": fmt.Sprintf("Failed to create zip entry for %s", filename)})
			return
		}

		// 写入JPG数据
		_, err = zipFile.Write(jpgBuf.Bytes())
		if err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": fmt.Sprintf("Failed to write JPG data for %s", filename)})
			return
		}
	}

	// 关闭ZIP写入器
	err = zipWriter.Close()
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to create zip file"})
		return
	}

	// 设置响应头，提示浏览器下载ZIP文件
	c.Header("Content-Disposition", "attachment; filename=converted_images.zip")
	c.Header("Content-Type", "application/zip")

	// 返回ZIP文件
	c.Data(http.StatusOK, "application/zip", buf.Bytes())
}
