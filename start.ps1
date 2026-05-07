#!/usr/bin/env pwsh
#Requires -Version 5.1
# OpenMAIC 一键启动脚本

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$Host.UI.RawUI.WindowTitle = "OpenMAIC 启动脚本"

function Write-Status {
    param([string]$Message)
    Write-Host $Message -ForegroundColor Cyan
}

function Write-Success {
    param([string]$Message)
    Write-Host $Message -ForegroundColor Green
}

function Write-ErrorMsg {
    param([string]$Message)
    Write-Host $Message -ForegroundColor Red
}

function Write-Warn {
    param([string]$Message)
    Write-Host $Message -ForegroundColor Yellow
}

Write-Host "========================================" -ForegroundColor Blue
Write-Host "      OpenMAIC 本地启动脚本" -ForegroundColor Blue
Write-Host "========================================" -ForegroundColor Blue
Write-Host ""

# 检查 Node.js
$nodeVersion = $null
try {
    $nodeVersion = node --version 2>$null
} catch {
    Write-ErrorMsg "[错误] 未检测到 Node.js，请先安装 Node.js >= 20.9.0"
    Write-Host "下载地址: https://nodejs.org/" -ForegroundColor Yellow
    Read-Host "按 Enter 键退出"
    exit 1
}

$nodeMajor = [int]($nodeVersion -replace 'v' -split '\.')[0]
if ($nodeMajor -lt 20) {
    Write-ErrorMsg "[错误] Node.js 版本过低: $nodeVersion，需要 >= 20.9.0"
    Read-Host "按 Enter 键退出"
    exit 1
}
Write-Success "[✓] Node.js 版本: $nodeVersion"

# 检查 pnpm
$pnpmVersion = $null
try {
    $pnpmVersion = pnpm --version 2>$null
} catch {
    Write-Warn "[信息] 未检测到 pnpm，正在尝试全局安装..."
    npm install -g pnpm
    if ($LASTEXITCODE -ne 0) {
        Write-ErrorMsg "[错误] pnpm 安装失败，请手动运行: npm install -g pnpm"
        Read-Host "按 Enter 键退出"
        exit 1
    }
    $pnpmVersion = pnpm --version
}
Write-Success "[✓] pnpm 版本: $pnpmVersion"

# 检查并安装依赖
if (-not (Test-Path "node_modules")) {
    Write-Host ""
    Write-Status "[信息] 首次运行，正在安装依赖..."
    pnpm install
    if ($LASTEXITCODE -ne 0) {
        Write-ErrorMsg "[错误] 依赖安装失败"
        Read-Host "按 Enter 键退出"
        exit 1
    }
} else {
    Write-Success "[✓] 依赖已安装"
}

# 检查 workspace packages 构建产物
$packages = @(
    @{ Name = "mathml2omml"; Path = "packages/mathml2omml/dist" },
    @{ Name = "pptxgenjs"; Path = "packages/pptxgenjs/dist" }
)

foreach ($pkg in $packages) {
    if (-not (Test-Path $pkg.Path)) {
        Write-Warn "[信息] 正在构建 workspace package: $($pkg.Name)..."
        Push-Location "packages/$($pkg.Name)"
        pnpm run build
        Pop-Location
    }
}

# 检查 .env.local
if (-not (Test-Path ".env.local")) {
    if (Test-Path ".env.example") {
        Write-Warn "[信息] 未找到 .env.local，正在从 .env.example 创建..."
        Copy-Item ".env.example" ".env.local"
        Write-Warn "[提醒] 请编辑 .env.local 文件，配置你需要的 API Keys"
    }
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "      正在启动 OpenMAIC 开发服务器..." -ForegroundColor Green
Write-Host "      默认地址: http://localhost:3001" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
Write-Host "提示: 按 Ctrl+C 停止服务器" -ForegroundColor DarkGray
Write-Host ""

# 后台启动浏览器打开任务（等待服务器就绪，以无痕/隐身模式打开确保无缓存）
$null = Start-Job -ScriptBlock {
    $port = 3001
    Start-Sleep -Seconds 7
    $edge = Get-Command "msedge" -ErrorAction SilentlyContinue
    if ($edge) {
        Start-Process $edge.Source -ArgumentList @("--inprivate", "http://localhost:$port")
        return
    }
    $chrome = Get-Command "chrome" -ErrorAction SilentlyContinue
    if ($chrome) {
        Start-Process $chrome.Source -ArgumentList @("--incognito", "http://localhost:$port")
        return
    }
    Start-Process "http://localhost:$port"
}

# 启动开发服务器
pnpm dev -p 3001

Read-Host "按 Enter 键退出"
