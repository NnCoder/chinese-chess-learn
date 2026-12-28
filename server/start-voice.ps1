param([ValidateSet('中文男','中文女')][string]$Speaker='中文男')
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$python = Join-Path $root '.cosyvoice\env\Scripts\python.exe'
if (-not (Test-Path $python)) { throw 'Missing .cosyvoice environment' }
$env:YIJIE_SPEAKER = $Speaker
& $python -X utf8 -u (Join-Path $PSScriptRoot 'cosyvoice_local.py')
exit $LASTEXITCODE
