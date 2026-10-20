# Maqlama - project setup for Windows (PowerShell). Run via tool\setup.bat or:
#   powershell -ExecutionPolicy Bypass -File tool\setup.ps1
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    Write-Host 'ERROR: flutter was not found in PATH. Install Flutter and reopen the terminal.' -ForegroundColor Red
    exit 1
}

# 1) Back up our own files: "flutter create ." must not replace them.
$bk = '.setup_backup'
if (Test-Path $bk) { Remove-Item $bk -Recurse -Force }
New-Item -ItemType Directory -Path $bk | Out-Null
Copy-Item lib, test -Destination $bk -Recurse
Copy-Item pubspec.yaml, analysis_options.yaml -Destination $bk

# 2) Generate the Android scaffolding.
flutter create --org com.maqlama --project-name maqlama --platforms android .
if ($LASTEXITCODE -ne 0) { throw 'flutter create failed' }

# 3) Restore our files and drop the template test (it references a MyApp class that does not exist here).
Remove-Item lib, test -Recurse -Force
Copy-Item (Join-Path $bk 'lib') . -Recurse
Copy-Item (Join-Path $bk 'test') . -Recurse
Copy-Item (Join-Path $bk 'pubspec.yaml'), (Join-Path $bk 'analysis_options.yaml') . -Force
Remove-Item $bk -Recurse -Force
if (Test-Path 'test\widget_test.dart') { Remove-Item 'test\widget_test.dart' -Force }

# 4) Replace the generated MainActivity (package com.maqlama.maqlama) with ours (com.maqlama.app) + Manifest + icons.
$gen = 'android\app\src\main\kotlin\com\maqlama\maqlama'
if (Test-Path $gen) { Remove-Item $gen -Recurse -Force }
Copy-Item 'android_overlay\app\src\*' 'android\app\src\' -Recurse -Force

# 5) applicationId / namespace + JUnit dependency (no BOM, Gradle-safe).
$utf8 = New-Object System.Text.UTF8Encoding $false
foreach ($f in 'android\app\build.gradle.kts', 'android\app\build.gradle') {
    if (Test-Path $f) {
        $path = (Resolve-Path $f).Path
        $c = [IO.File]::ReadAllText($path)
        $c = $c -replace 'com\.maqlama\.maqlama', 'com.maqlama.app'
        if ($c -notmatch 'junit:junit') {
            if ($f -like '*.kts') { $c += "`r`ndependencies {`r`n    testImplementation(`"junit:junit:4.13.2`")`r`n}`r`n" }
            else { $c += "`r`ndependencies {`r`n    testImplementation 'junit:junit:4.13.2'`r`n}`r`n" }
        }
        [IO.File]::WriteAllText($path, $c, $utf8)
    }
}

flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed' }
Write-Host ''
Write-Host 'Setup finished. Next: flutter doctor -v ; flutter analyze ; flutter test ; flutter run' -ForegroundColor Green
