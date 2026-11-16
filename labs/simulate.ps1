# Run from any directory: powershell -File labs/simulate.ps1
$ErrorActionPreference = 'Stop'
$simDir = Join-Path (Split-Path $PSScriptRoot -Parent) 'build/ghdl'
New-Item -ItemType Directory -Path $simDir -Force | Out-Null
Push-Location $simDir
try {
    $analyzed = @{}
    & ghdl -a --std=93 (Join-Path $PSScriptRoot 'common/tb/hc595_monitor.vhd')
    if ($LASTEXITCODE -ne 0) { throw "Analysis failed: display monitor" }
    foreach ($lab in @('lab01-keypad', 'lab02-breath', 'lab03-traffic', 'lab04-clock', 'lab06-temperature', 'lab09-mcpu')) {
        $dir = Join-Path $PSScriptRoot $lab
        $project = Get-ChildItem (Join-Path $dir 'project/*.ldf')
        [xml]$definition = Get-Content -Raw -LiteralPath $project.FullName
        $rtl = foreach ($source in $definition.SelectNodes('//Implementation/Source[@type="VHDL"]')) {
            $path = (Resolve-Path (Join-Path $project.DirectoryName $source.name)).Path
            if (!$analyzed.ContainsKey($path)) { $analyzed[$path] = $true; $path }
        }
        $tb = Get-ChildItem (Join-Path $dir 'tb/tb_*.vhd')
        $top = $tb.BaseName
        & ghdl -a --std=93 $rtl $tb.FullName
        if ($LASTEXITCODE -ne 0) { throw "Analysis failed: $lab" }
        & ghdl -e --std=93 $top
        if ($LASTEXITCODE -ne 0) { throw "Elaboration failed: $top" }
        & ghdl -r --std=93 $top --assert-level=error "--wave=$top.ghw"
        if ($LASTEXITCODE -ne 0) { throw "Simulation failed: $top" }
    }
} finally {
    Pop-Location
}
