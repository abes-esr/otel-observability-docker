# Crée un service account Grafana en rôle Viewer et imprime son token (à coller
# dans GRAFANA_MCP_TOKEN du fichier .env).
# Prérequis: Grafana démarré (docker compose up -d grafana) et credentials admin.
param(
    [string]$GrafanaUrl = "http://localhost:3000",
    [string]$AdminUser = $env:GRAFANA_ADMIN_USER,
    [string]$AdminPassword = $env:GRAFANA_ADMIN_PASSWORD
)

$ErrorActionPreference = "Stop"
$pair = "$($AdminUser):$($AdminPassword)"
$auth = "Basic " + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($pair))
$headers = @{ Authorization = $auth; "Content-Type" = "application/json" }

# 1. Cherche un service account "mcp-readonly" existant
$sas = Invoke-RestMethod -Uri "$GrafanaUrl/api/serviceaccounts/search?query=mcp-readonly&perPage=5" -Headers $headers -Method Get
$sa = $sas.serviceAccounts | Where-Object { $_.name -eq "mcp-readonly" } | Select-Object -First 1

# 2. Sinon le crée
if (-not $sa) {
    $body = @{ name = "mcp-readonly"; description = "Read-only MCP server"; role = "Viewer" } | ConvertTo-Json
    $sa = Invoke-RestMethod -Uri "$GrafanaUrl/api/serviceaccounts" -Headers $headers -Method Post -Body $body
    Write-Host "Service account créé (id: $($sa.id), rôle Viewer)."
} else {
    Write-Host "Service account existant (id: $($sa.id))."
}

# 3. Génère un token (valide par défaut)
$tokenBody = @{ name = "mcp-token"; secondsToLive = 0 } | ConvertTo-Json
$token = Invoke-RestMethod -Uri "$GrafanaUrl/api/serviceaccounts/$($sa.id)/tokens" -Headers $headers -Method Post -Body $tokenBody

Write-Host ""
Write-Host "Token généré. Ajoutez-le dans .env : GRAFANA_MCP_TOKEN=$($token.key)" -ForegroundColor Green
Write-Host "Puis : docker compose up -d mcp-grafana"