param(
    [ValidateSet('All', 'Windows', 'Web')][string]$Target = 'All',
    [switch]$SkipTest,
    [switch]$SkipAnalyze
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$tools = Join-Path $root '.build-tools'
$useLocalTools = Test-Path -LiteralPath (Join-Path $tools 'flutter\bin\cache\flutter_tools.snapshot')

function Invoke-Step($title, [scriptblock]$action) {
    Write-Host ""
    Write-Host "==> $title" -ForegroundColor Cyan
    & $action
}

# Check running Windows app before replacing dist/yijie-windows
if ($Target -in 'All', 'Windows') {
    $running = Get-Process -Name yijie -ErrorAction SilentlyContinue
    if ($running) {
        throw "yijie.exe is currently running (PID: $($running.Id -join ', ')). Please close it first before repackaging."
    }
}

$buildClient = if ($useLocalTools) { Join-Path $tools 'client' } else { Join-Path $root 'client' }
$buildDir = if ($useLocalTools) { Join-Path $tools 'client\build' } else { Join-Path $root 'client\build' }

if ($useLocalTools) {
    $env:Path = "$tools\flutter\bin;$tools;$env:Path"
    $env:PUB_CACHE = Join-Path $tools 'pub'
    $env:NUGET_PACKAGES = Join-Path $tools 'nuget'
    $env:FLUTTER_ROOT = Join-Path $tools 'flutter'
    $env:FLUTTER_STORAGE_BASE_URL = 'https://storage.flutter-io.cn'
    $env:FLUTTER_SUPPRESS_ANALYTICS = 'true'
    $env:CI = 'true'
    $dart = Join-Path $tools 'flutter\bin\cache\dart-sdk\bin\dart.exe'
    $flutterTool = Join-Path $tools 'flutter\bin\cache\flutter_tools.snapshot'

    Invoke-Step 'Sync client source and assets to .build-tools/client' {
        Copy-Item (Join-Path $root 'client\lib\*.dart') (Join-Path $buildClient 'lib') -Force
        Copy-Item (Join-Path $root 'client\test\*.dart') (Join-Path $buildClient 'test') -Force
        Copy-Item (Join-Path $root 'client\assets\*') (Join-Path $buildClient 'assets') -Recurse -Force
        if (Test-Path -LiteralPath (Join-Path $root 'client\web')) {
            Copy-Item (Join-Path $root 'client\web\*') (Join-Path $buildClient 'web') -Recurse -Force
        }
        $winIcon = Join-Path $root 'client\windows\runner\resources\app_icon.ico'
        $btWinIconDir = Join-Path $buildClient 'windows\runner\resources'
        if ((Test-Path -LiteralPath $winIcon) -and (Test-Path -LiteralPath $btWinIconDir)) {
            Copy-Item $winIcon $btWinIconDir -Force
        }
        $btWinRunnerDir = Join-Path $buildClient 'windows\runner'
        if (Test-Path -LiteralPath $btWinRunnerDir) {
            foreach ($f in @('main.cpp', 'CMakeLists.txt')) {
                $src = Join-Path $root "client\windows\runner\$f"
                if (Test-Path -LiteralPath $src) {
                    Copy-Item $src $btWinRunnerDir -Force
                }
            }
        }
        Copy-Item (Join-Path $root 'client\pubspec.yaml'), (Join-Path $root 'client\courses.json'), (Join-Path $root 'client\games.json') $buildClient -Force
    }
}

function Invoke-Flutter([string[]]$arguments) {
    if ($useLocalTools) {
        & $dart $flutterTool --no-version-check @arguments
    } else {
        & flutter @arguments
    }
    if ($LASTEXITCODE -ne 0) {
        throw "Flutter command failed ($LASTEXITCODE): flutter $($arguments -join ' ')"
    }
}

Push-Location $buildClient
try {
    if (-not $SkipAnalyze) {
        Invoke-Step 'Run Dart static analysis' {
            if ($useLocalTools) {
                & $dart analyze
            } else {
                & dart analyze
            }
            if ($LASTEXITCODE -ne 0) {
                throw "dart analyze failed ($LASTEXITCODE)"
            }
        }
    }

    if (-not $SkipTest) {
        Invoke-Step 'Run Flutter tests' {
            Invoke-Flutter @('test', '--no-pub', '--reporter', 'compact')
        }
    }

    if ($Target -in 'All', 'Windows') {
        Invoke-Step 'Build Windows Release' {
            Invoke-Flutter @('build', 'windows', '--release', '--no-pub')
        }
    }

    if ($Target -in 'All', 'Web') {
        Invoke-Step 'Build Web Release' {
            Invoke-Flutter @('build', 'web', '--release', '--no-pub', '--no-web-resources-cdn', '--no-wasm-dry-run')
        }
    }
} finally {
    Pop-Location
}

$dist = Join-Path $root 'dist'
if ($Target -in 'All', 'Windows') {
    $winDist = Join-Path $dist 'yijie-windows'
    if (Test-Path -LiteralPath $winDist) {
        Remove-Item -LiteralPath $winDist -Recurse -Force
    }
}
if ($Target -in 'All', 'Web') {
    $webDist = Join-Path $dist 'yijie-flutter-web'
    if (Test-Path -LiteralPath $webDist) {
        Remove-Item -LiteralPath $webDist -Recurse -Force
    }
}

Invoke-Step 'Package outputs into dist/' {
    $pkgScript = Join-Path $PSScriptRoot 'package.ps1'
    if ($useLocalTools) {
        if ($Target -in 'All', 'Windows') { & $pkgScript -Target Windows -BuildDirectory $buildDir }
        if ($Target -in 'All', 'Web') { & $pkgScript -Target Web -BuildDirectory $buildDir }
    } else {
        if ($Target -in 'All', 'Windows') { & $pkgScript -Target Windows }
        if ($Target -in 'All', 'Web') { & $pkgScript -Target Web }
    }
}

Write-Host ""
Write-Host "Done!" -ForegroundColor Green
if ($Target -in 'All', 'Windows') {
    Write-Host "  Windows: dist\yijie-windows\yijie.exe"
}
if ($Target -in 'All', 'Web') {
    Write-Host "  Web:     cd dist\yijie-flutter-web && node server.cjs  ->  http://localhost:4180"
}
