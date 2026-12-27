@echo off
rem 本地预览网页版：起一个静态服务器，然后打开浏览器（需要本机有 Node.js）
cd /d "%~dp0"
if not exist "build\web\index.html" (
  echo 还没导出网页版。先在本目录运行：
  echo   godot --headless --path . --export-release "Web" build/web/index.html
  pause
  exit /b 1
)
start "shoutan-web" /min cmd /c node "%~dp0tools\serve_web.mjs"
ping -n 3 127.0.0.1 >nul
start "" "http://127.0.0.1:8765/"
