$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$node = (Get-Command node -CommandType Application).Source
if ($env:AI_BASE_URL -or $env:DEEPSEEK_API_KEY) {
    & $node server.cjs
    exit $LASTEXITCODE
}
$secret = Read-Host 'DeepSeek API Key (hidden)' -AsSecureString
if ($secret.Length -eq 0) { throw 'Empty API key' }
try {
    $env:DEEPSEEK_API_KEY = [System.Net.NetworkCredential]::new('', $secret).Password
    & $node server.cjs
} finally {
    Remove-Item Env:DEEPSEEK_API_KEY -ErrorAction SilentlyContinue
    $secret.Dispose()
}
