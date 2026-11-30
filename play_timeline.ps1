<#
  时间轴播放器（风物之诗琴）
  读 midi2keys.py 生成的 timeline.txt：每行 "<毫秒>\t<键>[+<键>...]"
  用法
    .\play_timeline.ps1 -DryRun
    .\play_timeline.ps1 -FromMs 0 -ToMs 30000 -Countdown 5
#>
[CmdletBinding()]
param(
    [string]$File = 'C:\Users\33485\.dsh\dsh_orb\timeline.txt',
    [int]$FromMs = 0,
    [int]$ToMs = 0,
    [int]$Countdown = 5,
    [int]$HoldMs = 45,
    [int]$Limit = 0,
    [switch]$DryRun,
    [switch]$FocusGame
)
$ErrorActionPreference = 'Stop'

$events = New-Object System.Collections.Generic.List[object]
foreach ($line in (Get-Content -LiteralPath $File -Encoding UTF8)) {
    $t = $line.Trim()
    if ($t -eq '' -or $t.StartsWith('#')) { continue }
    $parts = $t -split "`t"
    if ($parts.Count -lt 2) { continue }
    $ms = 0
    if (-not [int]::TryParse($parts[0].Trim(), [ref]$ms)) { continue }
    if ($FromMs -gt 0 -and $ms -lt $FromMs) { continue }
    if ($ToMs -gt 0 -and $ms -gt $ToMs) { continue }
    $keys = $parts[1].Trim().ToCharArray() | Where-Object { $_ -ne '+' }
    if ($keys.Count -eq 0) { continue }
    $events.Add([pscustomobject]@{ Time = [double]$ms; Keys = @($keys) })
    if ($Limit -gt 0 -and $events.Count -ge $Limit) { break }
}
if ($events.Count -eq 0) { Write-Host '没有可播放的事件。' -ForegroundColor Red; return }
$events = $events | Sort-Object Time
$first = $events[0].Time
foreach ($e in $events) { $e.Time = $e.Time - $first }
$total = $events[-1].Time

Write-Host ''
Write-Host ("事件 {0} 个   时长 {1:N1} 秒   按键保持 {2} ms" -f $events.Count, ($total/1000), $HoldMs) -ForegroundColor Cyan
Write-Host '---- 前 20 个 ----' -ForegroundColor Yellow
foreach ($e in ($events | Select-Object -First 20)) {
    Write-Host ("{0,7:N2}s -> {1}" -f ($e.Time/1000), ($e.Keys -join '+'))
}
Write-Host ''
if ($DryRun) { Write-Host '空跑结束，未发送按键。' -ForegroundColor Yellow; return }

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class Lyre4 {
    [DllImport("user32.dll")] public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr dwExtraInfo);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    public const uint KEYUP = 0x0002;
}
"@
if ($FocusGame) {
    $p = Get-Process -Name 'YuanShen' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($p -and $p.MainWindowHandle -ne 0) { [Lyre4]::SetForegroundWindow($p.MainWindowHandle) | Out-Null }
}
$isAdmin = $false
try {
    $pr = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    $isAdmin = $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
} catch { }
if (-not $isAdmin) {
    Write-Host ''
    Write-Host '[警告] 当前进程不是管理员权限。' -ForegroundColor Yellow
    Write-Host '        原神通常是提权运行的，Windows 的 UIPI 会直接拦掉按键。' -ForegroundColor Yellow
    Write-Host '        解决：完全退出 DSH → 右键快捷方式 → 以管理员身份运行 → 再试。' -ForegroundColor Yellow
    Write-Host ''
}
for ($s = $Countdown; $s -gt 0; $s--) {
    Write-Host ("{0} 秒后开始…（切到游戏、琴界面打开）" -f $s) -ForegroundColor Yellow
    Start-Sleep -Seconds 1
}
Write-Host '开始！' -ForegroundColor Cyan
$sw = [Diagnostics.Stopwatch]::StartNew()
foreach ($e in $events) {
    while ($sw.ElapsedMilliseconds -lt $e.Time) { Start-Sleep -Milliseconds 1 }
    $vks = $e.Keys | ForEach-Object { [byte][char]$_ }
    foreach ($vk in $vks) { [Lyre4]::keybd_event($vk, 0, 0, [UIntPtr]::Zero) }
    Start-Sleep -Milliseconds $HoldMs
    foreach ($vk in $vks) { [Lyre4]::keybd_event($vk, 0, [Lyre4]::KEYUP, [UIntPtr]::Zero) }
}
$sw.Stop()
Write-Host ("演奏结束，用时 {0:N1} 秒。" -f $sw.Elapsed.TotalSeconds) -ForegroundColor Green
