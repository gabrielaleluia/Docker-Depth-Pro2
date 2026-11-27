# VRAM monitor used by DepthPro2.bat / Monitor de VRAM usado pelo DepthPro2.bat.
# Runs silently in the background: one nvidia-smi process reports GPU 0 once per interval (-lms).
# Stops when the "stop" file appears in -Dir and writes the peaks to result.txt.
# Roda em segundo plano, sem mostrar nada; grava os picos em result.txt ao parar.
param([Parameter(Mandatory = $true)][string]$Dir, [int]$IntervalMs = 1000)
$ErrorActionPreference = 'SilentlyContinue'
$query = '--query-gpu=memory.used,memory.total --format=csv,noheader,nounits -i 0'

function Parse($line) {
    if (-not $line) { return $null }
    $p = $line -split ',\s*'
    if ($p.Count -lt 2) { return $null }
    try { [pscustomobject]@{ Used = [int]$p[0]; Total = [int]$p[1] } } catch { $null }
}

$s = Parse ((& nvidia-smi $query.Split(' ')) | Select-Object -First 1)
if (-not $s) { Set-Content (Join-Path $Dir 'ready') 'nogpu'; exit }
$base = $s.Used; $total = $s.Total; $peakTask = 0; $peakUsed = $base

$si = New-Object Diagnostics.ProcessStartInfo 'nvidia-smi', "$query -lms $IntervalMs"
$si.RedirectStandardOutput = $true; $si.UseShellExecute = $false; $si.CreateNoWindow = $true
$proc = [Diagnostics.Process]::Start($si)
$sw = [Diagnostics.Stopwatch]::StartNew()
Set-Content (Join-Path $Dir 'ready') 'ok'

$stopFile = Join-Path $Dir 'stop'
while (-not (Test-Path $stopFile)) {
    $line = $proc.StandardOutput.ReadLine()
    if ($null -eq $line) { break }
    $s = Parse $line
    if (-not $s) { continue }
    $t = [math]::Max(0, $s.Used - $base)
    if ($t -gt $peakTask) { $peakTask = $t }
    if ($s.Used -gt $peakUsed) { $peakUsed = $s.Used }
}
try { $proc.Kill() } catch {}
@("TASKMB=$peakTask", "PEAKMB=$peakUsed", "BASEMB=$base", "TOTALMB=$total", "SECS=$([int]$sw.Elapsed.TotalSeconds)") |
    Set-Content (Join-Path $Dir 'result.txt')
