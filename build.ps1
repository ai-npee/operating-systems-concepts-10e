param()
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$xelatex = (Get-Command xelatex -ErrorAction Stop).Source
$work = Join-Path ([System.IO.Path]::GetTempPath()) ('osconcepts-build-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work | Out-Null
$ok = $false
try {
    Copy-Item -LiteralPath (Join-Path $root 'latex') -Destination $work -Recurse
    Push-Location (Join-Path $work 'latex')
    try {
        for ($pass = 1; $pass -le 2; $pass++) {
            & $xelatex '-no-shell-escape' '-halt-on-error' '-interaction=nonstopmode' '-file-line-error' 'main.tex'
            if ($LASTEXITCODE -ne 0) { throw "XeLaTeX pass $pass failed ($LASTEXITCODE)." }
        }
        if (-not (Test-Path -LiteralPath 'main.pdf' -PathType Leaf)) { throw 'Missing PDF.' }
        $dist = Join-Path $root 'dist'
        New-Item -ItemType Directory -Path $dist -Force | Out-Null
        Copy-Item -LiteralPath 'main.pdf' -Destination (Join-Path $dist '操作系统概念（原书第10版）.pdf') -Force
        $ok = $true
    } finally { Pop-Location }
} finally {
    if ($ok) {
        $temp = [System.IO.Path]::GetFullPath([System.IO.Path]::GetTempPath()).TrimEnd('\') + '\'
        $resolved = (Resolve-Path -LiteralPath $work).Path
        if ($resolved.StartsWith($temp, [StringComparison]::OrdinalIgnoreCase) -and (Split-Path -Leaf $resolved) -match '^osconcepts-build-[0-9a-f]{32}$') {
            Remove-Item -LiteralPath $resolved -Recurse -Force
        }
    } else { Write-Warning "Build files retained at $work" }
}
