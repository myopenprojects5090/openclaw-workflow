param(
    [Parameter(Mandatory = $true)]
    [string] $MediaPath
)

$ErrorActionPreference = "Stop"

$modelPath = "D:\OpenClawOpenCodeWorkflow\models\whisper\ggml-base.en.bin"
if (-not (Test-Path -LiteralPath $modelPath)) {
    throw "Whisper model not found: $modelPath"
}

$workDir = Join-Path ([System.IO.Path]::GetTempPath()) ("openclaw-whisper-" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $workDir | Out-Null

try {
    $wavPath = Join-Path $workDir "input.wav"
    $outBase = Join-Path $workDir "transcript"
    $txtPath = "$outBase.txt"
    $ffmpegLog = Join-Path $workDir "ffmpeg.log"
    $whisperLog = Join-Path $workDir "whisper.log"

    & ffmpeg -hide_banner -loglevel error -y -i $MediaPath -ar 16000 -ac 1 -c:a pcm_s16le $wavPath *> $ffmpegLog
    if ($LASTEXITCODE -ne 0) {
        throw "ffmpeg failed with exit code $LASTEXITCODE"
    }

    & whisper-cli -m $modelPath -f $wavPath -l en -otxt -of $outBase -np -nt *> $whisperLog
    if ($LASTEXITCODE -ne 0) {
        throw "whisper-cli failed with exit code $LASTEXITCODE"
    }

    if (-not (Test-Path -LiteralPath $txtPath)) {
        throw "Whisper transcript file was not created."
    }

    (Get-Content -LiteralPath $txtPath -Raw).Trim()
}
finally {
    Remove-Item -LiteralPath $workDir -Recurse -Force -ErrorAction SilentlyContinue
}
