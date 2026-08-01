$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
$comfyRoot = Join-Path $projectRoot 'third_party\comfyui_spar3d\ComfyUI'
$python = Join-Path $projectRoot 'third_party\comfyui_spar3d\.venv\Scripts\python.exe'
$sharedRoot = Join-Path $env:LOCALAPPDATA 'Comfy-Desktop\ComfyUI-Shared'
$modelConfig = Join-Path $env:APPDATA 'Comfy Desktop\shared_model_paths.yaml'

foreach ($requiredPath in @($comfyRoot, $python, $sharedRoot, $modelConfig)) {
    if (-not (Test-Path -LiteralPath $requiredPath)) {
        throw "SPAR3D path not found: $requiredPath"
    }
}

# RTX 3060 12GB profile recommended by the official SPAR3D implementation.
$env:SPAR3D_LOW_VRAM = '1'
$env:PYTHONUTF8 = '1'

$inputDirectory = Join-Path $sharedRoot 'input'
$outputDirectory = Join-Path $sharedRoot 'output'
New-Item -ItemType Directory -Force -Path $inputDirectory, $outputDirectory | Out-Null

Push-Location $comfyRoot
try {
    & $python -s main.py `
        --listen 127.0.0.1 `
        --port 8189 `
        --disable-auto-launch `
        --input-directory $inputDirectory `
        --output-directory $outputDirectory `
        --extra-model-paths-config $modelConfig
    exit $LASTEXITCODE
}
finally {
    Pop-Location
}
