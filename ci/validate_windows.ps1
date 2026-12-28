$ErrorActionPreference = "Stop"
$root = (Resolve-Path ".").Path
$godot = $env:GODOT
if (-not (Test-Path $godot)) { throw "Godot executable not found: $godot" }

foreach ($required in @("project.godot", "export_presets.cfg", "scenes/main/boot.tscn")) {
    $path = Join-Path $root $required
    if (-not (Test-Path $path) -or (Get-Item $path).Length -le 0) { throw "Missing required file: $required" }
}
$presets = Get-Content (Join-Path $root "export_presets.cfg") -Raw
if ($presets -notmatch 'name="Android"') { throw "Android export preset missing" }
if ($presets -notmatch 'name="Windows Desktop"') { throw "Windows export preset missing" }

$logDir = Join-Path $root "builds/logs"
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
New-Item -ItemType File -Force -Path (Join-Path $root "builds/.gdignore") | Out-Null

function Invoke-GodotCheck([string]$Name, [string[]]$GodotArgs) {
    $log = Join-Path $logDir ($Name + ".log")
    Write-Host "Running Godot check: $Name"
    & $godot --headless --path $root @GodotArgs *> $log
    $code = $LASTEXITCODE
    $contents = Get-Content $log -Raw
    Write-Host $contents
    if ($code -ne 0) { throw "Godot exited with code $code ($Name)" }
    $bad = Select-String -Path $log -Pattern "SCRIPT ERROR|Parse Error|Failed to load script|Failed loading resource|Invalid access to property|Invalid call|ERROR:"
    if ($bad) { throw "Godot reported script/runtime errors during $Name" }
    return $contents
}

Invoke-GodotCheck "import" @("--import") | Out-Null
$smoke = Invoke-GodotCheck "smoke" @("--fixed-fps", "60", "res://tests/smoke_test.tscn")
if ($smoke -notmatch "SMOKE_TEST_PASSED") { throw "Smoke test did not report SMOKE_TEST_PASSED" }
Invoke-GodotCheck "launch" @("--fixed-fps", "60", "--quit-after", "600") | Out-Null
Write-Host "Godot validation passed."
