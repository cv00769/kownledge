# =============================================================================
# install-skills.ps1
# 一键安装 ComposioHQ/awesome-claude-skills 仓库中的全部 skill 到
#   $env:USERPROFILE\.cursor\skills\
# 跳过没有 SKILL.md 的子目录(它们通常是 plugin bundle 或 monorepo)。
# =============================================================================

$ErrorActionPreference = 'Stop'
$ProgressPreference    = 'SilentlyContinue'

# ---- 配置 -------------------------------------------------------------------
$RepoOwner      = 'ComposioHQ'
$RepoName       = 'awesome-claude-skills'
$Branch         = 'master'
$InstallRoot    = Join-Path $env:USERPROFILE '.cursor\skills'
$TmpZip         = Join-Path $env:TEMP "$RepoName.zip"
$TmpExtract     = Join-Path $env:TEMP "$RepoName-extract"
$CdnBase        = "https://cdn.jsdelivr.net/gh/$RepoOwner/$RepoName@$Branch"

# ---- 仓库的顶层 skill 列表 --------------------------------------------------
$Skills = @(
    'artifacts-builder',
    'brand-guidelines',
    'canvas-design',
    'changelog-generator',
    'competitive-ads-extractor',
    'composio-skills',
    'connect',
    'connect-apps',
    'connect-apps-plugin',
    'content-research-writer',
    'developer-growth-analysis',
    'document-skills',
    'domain-name-brainstormer',
    'file-organizer',
    'image-enhancer',
    'internal-comms',
    'invoice-organizer',
    'langsmith-fetch',
    'lead-research-assistant',
    'mcp-builder',
    'meeting-insights-analyzer',
    'raffle-winner-picker',
    'skill-creator',
    'skill-share',
    'slack-gif-creator',
    'tailored-resume-generator',
    'template-skill',
    'theme-factory',
    'twitter-algorithm-optimizer',
    'video-downloader',
    'webapp-testing'
)

# ---- 准备 -------------------------------------------------------------------
Write-Host "==> 目标目录: $InstallRoot" -ForegroundColor Cyan
if (-not (Test-Path $InstallRoot)) {
    New-Item -ItemType Directory -Path $InstallRoot -Force | Out-Null
    Write-Host "    (已创建)" -ForegroundColor DarkGray
}

# ---- 方式 1:下载整个 zipball -----------------------------------------------
$ZipUrl = "https://github.com/$RepoOwner/$RepoName/archive/refs/heads/$Branch.zip"
Write-Host "==> 下载 zipball: $ZipUrl" -ForegroundColor Cyan
try {
    Invoke-WebRequest -Uri $ZipUrl -OutFile $TmpZip -UseBasicParsing -TimeoutSec 120
    $sizeMB = [math]::Round((Get-Item $TmpZip).Length / 1MB, 2)
    Write-Host "    下载完成: $sizeMB MB" -ForegroundColor DarkGray
} catch {
    Write-Host "    [警告] zipball 下载失败: $($_.Exception.Message)" -ForegroundColor Yellow
    Write-Host "    将回退到逐个 skill 通过 jsDelivr CDN 拉取。" -ForegroundColor Yellow
    $TmpZip = $null
}

if ($TmpZip -and (Test-Path $TmpZip)) {
    Write-Host "==> 解压到临时目录..." -ForegroundColor Cyan
    if (Test-Path $TmpExtract) { Remove-Item -Recurse -Force $TmpExtract }
    Expand-Archive -Path $TmpZip -DestinationPath $TmpExtract -Force

    $RepoRoot = Join-Path $TmpExtract "$RepoName-$Branch"

    Write-Host "==> 复制 skill 子目录到 $InstallRoot ..." -ForegroundColor Cyan
    $Copied = 0
    $Skipped = 0
    foreach ($skill in $Skills) {
        $src = Join-Path $RepoRoot $skill
        $dst = Join-Path $InstallRoot $skill
        if (-not (Test-Path $src)) {
            Write-Host "    [跳过] 不存在: $skill" -ForegroundColor DarkGray
            $Skipped++
            continue
        }
        $skillMd = Join-Path $src 'SKILL.md'
        if (-not (Test-Path $skillMd)) {
            Write-Host "    [跳过] 无 SKILL.md: $skill" -ForegroundColor DarkGray
            $Skipped++
            continue
        }
        if (Test-Path $dst) {
            Remove-Item -Recurse -Force $dst
        }
        Copy-Item -Path $src -Destination $dst -Recurse -Force
        $Copied++
    }

    Remove-Item -Recurse -Force $TmpExtract -ErrorAction SilentlyContinue
    Remove-Item -Force $TmpZip -ErrorAction SilentlyContinue

    Write-Host ""
    Write-Host "==> 完成。" -ForegroundColor Green
    Write-Host "    安装: $Copied  跳过: $Skipped" -ForegroundColor Green
    Write-Host "    位置: $InstallRoot" -ForegroundColor Green

} else {
    # ---- 方式 2:回退到 jsDelivr CDN 逐个拉 SKILL.md ---------------------
    Write-Host "==> 回退:从 jsDelivr 逐个拉取 SKILL.md ..." -ForegroundColor Cyan
    $Done = 0
    $Fail = 0
    foreach ($skill in $Skills) {
        $url  = "$CdnBase/$skill/SKILL.md"
        $dst  = Join-Path $InstallRoot $skill
        $dstMd = Join-Path $dst 'SKILL.md'
        try {
            if (-not (Test-Path $dst)) {
                New-Item -ItemType Directory -Path $dst -Force | Out-Null
            }
            Invoke-WebRequest -Uri $url -OutFile $dstMd -UseBasicParsing -TimeoutSec 30
            $Done++
            Write-Host "    [$Done] $skill" -ForegroundColor Green
        } catch {
            $Fail++
            Write-Host "    [失败] $skill : $($_.Exception.Message)" -ForegroundColor Yellow
        }
    }
    Write-Host ""
    Write-Host "==> 完成 (回退模式)。成功: $Done  失败: $Fail" -ForegroundColor Green
    Write-Host "    失败项通常需要附带 assets/scripts，仅 SKILL.md 也能用，但功能受限。"
}

# ---- 重启提示 ---------------------------------------------------------------
Write-Host ""
Write-Host "==> 下一步:在 Cursor 里开一个新 session (或重启 IDE) 以加载新 skill。" -ForegroundColor Cyan
Write-Host "    调用方式: skill-name(参数)  或在 Composer 里点 # 自动列出。" -ForegroundColor Cyan
