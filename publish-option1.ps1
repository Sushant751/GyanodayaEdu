param(
    [string]$ApiUrl = ""
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

Write-Host "1. Generating combined MonsterASP SQL script (database\DEPLOY_ALL_MONSTERASP.sql)..." -ForegroundColor Cyan
$sqlFiles = Get-ChildItem -Path (Join-Path $root "database") -Filter "*.sql" |
    Where-Object { $_.Name -match '^\d{2}_' } |
    Sort-Object Name

$combined = New-Object System.Text.StringBuilder
[void]$combined.AppendLine("-- Combined Gyanodaya Academy deployment script for pre-created SQL Server databases (MonsterASP.NET / Azure SQL)")
[void]$combined.AppendLine("-- Generated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
[void]$combined.AppendLine("SET ANSI_NULLS ON;")
[void]$combined.AppendLine("GO")
[void]$combined.AppendLine("SET QUOTED_IDENTIFIER ON;")
[void]$combined.AppendLine("GO")

foreach ($file in $sqlFiles) {
    $text = Get-Content -Path $file.FullName -Raw -Encoding UTF8
    # Strip CREATE DATABASE / USE GyanodayaAcademy blocks so the script runs against MonsterASP's assigned DB name
    $text = [regex]::Replace($text, "(?is)IF DB_ID\(N'GyanodayaAcademy'\)\s*IS NULL\s*BEGIN\s*CREATE DATABASE GyanodayaAcademy;\s*END;\s*GO\s*", "")
    $text = [regex]::Replace($text, "(?im)^\s*USE\s+GyanodayaAcademy\s*;?\s*(\r?\n\s*GO\b[^\r\n]*)?", "")
    [void]$combined.AppendLine("")
    [void]$combined.AppendLine("-- ============================================================================")
    [void]$combined.AppendLine("-- SOURCE: $($file.Name)")
    [void]$combined.AppendLine("-- ============================================================================")
    [void]$combined.AppendLine($text.Trim())
    [void]$combined.AppendLine("GO")
}

$deploySqlPath = Join-Path $root "database\DEPLOY_ALL_MONSTERASP.sql"
[System.IO.File]::WriteAllText($deploySqlPath, $combined.ToString(), [System.Text.UTF8Encoding]::new($false))

Write-Host "2. Publishing Gyanodaya.API (Release) -> .\publish\api..." -ForegroundColor Cyan
$apiPublishDir = Join-Path $root "publish\api"
dotnet publish (Join-Path $root "Gyanodaya.API\Gyanodaya.API.csproj") -c Release -o $apiPublishDir
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$zipPath = Join-Path $root "publish\gyanodaya-api.zip"
if (Test-Path $zipPath) { Remove-Item $zipPath -Force }
Compress-Archive -Path (Join-Path $apiPublishDir "*") -DestinationPath $zipPath -Force

if ($ApiUrl) {
    Write-Host "3. Building Gyanodaya.Web with VITE_API_URL=$ApiUrl..." -ForegroundColor Cyan
    Push-Location (Join-Path $root "Gyanodaya.Web")
    try {
        $env:VITE_API_URL = $ApiUrl.TrimEnd('/')
        npm run build
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    } finally {
        Remove-Item Env:VITE_API_URL -ErrorAction SilentlyContinue
        Pop-Location
    }
}

Write-Host "`nDone!" -ForegroundColor Green
Write-Host " - Combined SQL script: $deploySqlPath"
Write-Host " - Published API folder: $apiPublishDir"
Write-Host " - Published API zip:    $zipPath"
