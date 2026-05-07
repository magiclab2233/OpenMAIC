@echo off
setlocal EnableDelayedExpansion

title OpenMAIC 启动脚本

echo ========================================
echo      OpenMAIC 本地启动脚本
echo ========================================
echo.

:: 检查 Node.js
node --version >nul 2>&1
if errorlevel 1 (
    echo [错误] 未检测到 Node.js，请先安装 Node.js ^>= 20.9.0
    echo 下载地址: https://nodejs.org/
    pause
    exit /b 1
)

for /f "delims=" %%a in ('node --version') do set "NODE_VER=%%a"
for /f "delims=. tokens=1" %%a in ("%NODE_VER:v=%") do set "NODE_MAJOR=%%a"

if %NODE_MAJOR% LSS 20 (
    echo [错误] Node.js 版本过低: %NODE_VER%，需要 ^>= 20.9.0
    pause
    exit /b 1
)
echo [OK] Node.js 版本: %NODE_VER%

:: 检查 pnpm（注意：pnpm 是 .CMD 文件，必须用 call 调用）
call pnpm --version >nul 2>&1
if errorlevel 1 (
    echo [信息] 未检测到 pnpm，正在尝试全局安装...
    call npm install -g pnpm
    if errorlevel 1 (
        echo [错误] pnpm 安装失败，请手动运行: npm install -g pnpm
        pause
        exit /b 1
    )
)
for /f "delims=" %%a in ('call pnpm --version') do set "PNPM_VER=%%a"
echo [OK] pnpm 版本: %PNPM_VER%

:: 检查依赖
if not exist "node_modules" (
    echo.
    echo [信息] 首次运行，正在安装依赖...
    call pnpm install
    if errorlevel 1 (
        echo [错误] 依赖安装失败
        pause
        exit /b 1
    )
) else (
    echo [OK] 依赖已安装
)

:: 检查 workspace packages 是否构建
if not exist "packages\mathml2omml\dist" (
    echo [信息] 正在构建 workspace package: mathml2omml...
    pushd packages\mathml2omml
    call pnpm run build
    popd
)
if not exist "packages\pptxgenjs\dist" (
    echo [信息] 正在构建 workspace package: pptxgenjs...
    pushd packages\pptxgenjs
    call pnpm run build
    popd
)

echo.
echo ========================================
echo      正在启动 OpenMAIC 开发服务器...
echo      请访问: http://localhost:3001
echo ========================================
echo.

:: 后台启动浏览器打开任务（等待服务器就绪，以无痕/隐身模式打开确保无缓存）
start /b powershell -WindowStyle Hidden -Command "$p=3001; sleep 7; $e=(gcm msedge -ea 0); if($e){Start-Process $e.Source -ArgumentList @('--inprivate',\"http://localhost:$p\");exit} $c=(gcm chrome -ea 0); if($c){Start-Process $c.Source -ArgumentList @('--incognito',\"http://localhost:$p\");exit} Start-Process \"http://localhost:$p\""

call pnpm dev -p 3001

pause
