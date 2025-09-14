import { useState, useRef } from 'react';
import './App.css';

function App() {
  const [selectedFiles, setSelectedFiles] = useState([]);
  const [isConverting, setIsConverting] = useState(false);
  const [message, setMessage] = useState('');
  const fileInputRef = useRef(null);

  const handleFileChange = (event) => {
    const files = Array.from(event.target.files);
    setSelectedFiles(files);
    setMessage('');
  };

  const handleDrop = (event) => {
    event.preventDefault();
    const files = Array.from(event.dataTransfer.files);
    // 过滤只保留PNG文件
    const pngFiles = files.filter(file => file.name.endsWith('.png'));
    setSelectedFiles(pngFiles);
    setMessage('');
  };

  const handleDragOver = (event) => {
    event.preventDefault();
  };

  const handleConvert = async () => {
    if (selectedFiles.length === 0) {
      setMessage('Please select at least one PNG file.');
      return;
    }

    setIsConverting(true);
    setMessage('');

    const formData = new FormData();
    selectedFiles.forEach((file, index) => {
      formData.append('images', file);
    });

    try {
      const response = await fetch('/api/convert', {
        method: 'POST',
        body: formData,
      });

      if (response.ok) {
        // 创建下载链接
        const blob = await response.blob();
        const url = window.URL.createObjectURL(blob);
        const a = document.createElement('a');
        a.href = url;
        
        // 根据文件数量设置下载文件名
        if (selectedFiles.length === 1) {
          a.download = selectedFiles[0].name.replace('.png', '.jpg');
        } else {
          a.download = 'converted_images.zip';
        }
        
        document.body.appendChild(a);
        a.click();
        window.URL.revokeObjectURL(url);
        document.body.removeChild(a);
        setMessage(`Conversion successful! Download started.`);
      } else {
        const errorData = await response.json();
        setMessage(`Error: ${errorData.error}`);
      }
    } catch (error) {
      setMessage(`Error: ${error.message}`);
    } finally {
      setIsConverting(false);
    }
  };

  const handleClear = () => {
    setSelectedFiles([]);
    if (fileInputRef.current) {
      fileInputRef.current.value = '';
    }
    setMessage('');
  };

  return (
    <div className="app">
      <h1>PNG to JPG Converter</h1>
      <div className="converter">
        <div 
          className="drop-area"
          onDrop={handleDrop}
          onDragOver={handleDragOver}
          onClick={() => fileInputRef.current?.click()}
        >
          <p>Drag & drop PNG files here or click to select</p>
          <p className="hint">Supports single or multiple files</p>
          <input 
            ref={fileInputRef}
            type="file" 
            accept=".png" 
            onChange={handleFileChange} 
            multiple
            style={{ display: 'none' }}
          />
        </div>
        
        {selectedFiles.length > 0 && (
          <div className="file-list">
            <h3>Selected Files ({selectedFiles.length})</h3>
            <ul>
              {selectedFiles.map((file, index) => (
                <li key={index}>{file.name}</li>
              ))}
            </ul>
          </div>
        )}
        
        <div className="actions">
          <button 
            onClick={handleConvert} 
            disabled={isConverting || selectedFiles.length === 0}
          >
            {isConverting ? 'Converting...' : 'Convert to JPG'}
          </button>
          <button 
            onClick={handleClear}
            disabled={selectedFiles.length === 0}
          >
            Clear
          </button>
        </div>
        
        {message && <p className="message">{message}</p>}
      </div>
    </div>
  );
}

export default App;