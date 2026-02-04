# Environment switcher script for Hybrid Setup (Option 3)
# Usage: .\scripts\switch-env.ps1 [local|cloud]

param(
    [Parameter(Mandatory=$true)]
    [ValidateSet("local", "cloud")]
    [string]$Environment
)

if ($Environment -eq "local") {
    Copy-Item .env.local .env
    Write-Host "✅ Switched to LOCAL environment" -ForegroundColor Green
    Write-Host "   Elasticsearch: http://localhost:9200"
} elseif ($Environment -eq "cloud") {
    Copy-Item .env.cloud .env
    Write-Host "✅ Switched to CLOUD environment" -ForegroundColor Green
    Write-Host "   Make sure .env.cloud has your cloud credentials configured!"
}

