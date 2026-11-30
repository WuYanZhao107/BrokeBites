<#
  BrokeBites 一键部署到 Cloudflare Pages

  用法（在 D:\BrokeBites 里运行）：
    powershell -ExecutionPolicy Bypass -File .\deploy.ps1

  第一次运行会打开浏览器让你登录 Cloudflare，并自动创建 Pages 项目。
  需要：Flutter、Node.js（用来运行 Cloudflare 的 wrangler 工具）、env.json。
#>
param(
  # Cloudflare Pages 项目名，网址会是 https://<项目名>.pages.dev
  [string]$ProjectName = 'brokebites',
  # 跳过 flutter analyze（不建议）
  [switch]$SkipCheck
)

# 用退出码判断成败；Windows PowerShell 5.1 在 Stop 模式下重定向原生命令的 stderr 会误报错误
$ErrorActionPreference = 'Continue'
Set-Location $PSScriptRoot

function Step($text) { Write-Host "`n==> $text" -ForegroundColor Cyan }
function Fail($text) { Write-Host "`n[失败] $text" -ForegroundColor Red; exit 1 }

# ---- 0. 检查环境 ----
if (-not (Test-Path 'env.json')) {
  Fail '没找到 env.json。复制 env.example.json 为 env.json，填好 Supabase 地址和 key 再运行。'
}
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  Fail '找不到 flutter 命令，确认 Flutter 已安装并加入 PATH。'
}
if (-not (Get-Command npx -ErrorAction SilentlyContinue)) {
  Fail '找不到 npx。去 https://nodejs.org 安装 LTS 版 Node.js，装完重新打开 PowerShell。'
}

# ---- 1. 检查代码 ----
if (-not $SkipCheck) {
  Step '1/3 检查代码（flutter analyze）'
  flutter analyze --no-fatal-infos
  if ($LASTEXITCODE -ne 0) { Fail '代码检查没通过，先把上面的错误修好。' }
}

# ---- 2. 打包 ----
Step '2/3 打包网页（flutter build web --release）'
flutter build web --release --dart-define-from-file=env.json
if ($LASTEXITCODE -ne 0) { Fail '打包失败，看上面的报错。' }
if (-not (Test-Path 'build\web\index.html')) { Fail '打包结果里没有 index.html。' }

# ---- 3. 发布 ----
Step '3/3 发布到 Cloudflare Pages'
# 项目不存在时先创建（已存在会报错，忽略即可）
$projects = npx --yes wrangler pages project list 2>$null | Out-String
if ($projects -notmatch [regex]::Escape($ProjectName)) {
  npx --yes wrangler pages project create $ProjectName --production-branch main
  if ($LASTEXITCODE -ne 0) { Fail '创建 Cloudflare Pages 项目失败（可能是没登录，或项目名被占用，换个 -ProjectName 试试）。' }
}
npx --yes wrangler pages deploy build/web --project-name $ProjectName --branch main --commit-dirty=true
if ($LASTEXITCODE -ne 0) { Fail '发布失败，看上面的报错。' }

Write-Host "`n[完成] 已发布：https://$ProjectName.pages.dev" -ForegroundColor Green
Write-Host '朋友那边如果还是旧版本，让他们刷新一下页面。'
