param(
    [ValidateSet('All','Windows','Android','Web')][string]$Target='All',
    [string]$BuildDirectory
)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$build=if ($BuildDirectory) {
    (Resolve-Path -LiteralPath $BuildDirectory).Path
} else {
    Join-Path $root 'client/build'
}
$out=Join-Path $root 'dist'
New-Item -ItemType Directory -Force -Path $out | Out-Null
function Write-YijieFolder($name,$folder,$prefix,$required){
    $base=(Resolve-Path -LiteralPath (Join-Path $build $folder)).Path
    if (!(Test-Path -LiteralPath (Join-Path $base $required))) {throw "Missing $required"}
    $dest=Join-Path $out $name
    $app=Join-Path $dest $prefix
    New-Item -ItemType Directory -Force -Path $app | Out-Null
    Get-ChildItem -LiteralPath $base -Force | Copy-Item -Destination $app -Recurse -Force
    foreach($file in 'server.cjs','engine.js','coach.cjs','pikafish.cjs','start-ai.ps1'){
        Copy-Item -LiteralPath (Join-Path $root "server/$file") -Destination $dest -Force
    }
    Copy-Item -LiteralPath (Join-Path $root 'README.md') -Destination $dest -Force
    Write-Output $dest
}
if($Target -in 'All','Windows'){
    Write-YijieFolder 'yijie-windows' 'windows/x64/runner/Release' '' 'yijie.exe'
}
if($Target -in 'All','Web'){
    Write-YijieFolder 'yijie-flutter-web' 'web' 'web/' 'main.dart.js'
}
if($Target -in 'All','Android'){
    Copy-Item -LiteralPath (Join-Path $build 'app/outputs/flutter-apk/app-release.apk') -Destination (Join-Path $out 'yijie-android.apk') -Force
}

