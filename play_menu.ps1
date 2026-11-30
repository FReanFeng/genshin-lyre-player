# !! 本文件必须保存为 UTF-8 带 BOM：点歌.bat 用的是 Windows PowerShell 5.1，没有 BOM 会把中文当 GBK，整段数组解析失败。
<#
  点歌台 · 原神风物之诗琴
  用法：
    .\play_menu.ps1            交互式选歌
    .\play_menu.ps1 -List      只列出曲目
    .\play_menu.ps1 -Song 5 -Seconds 60   直接放第 5 首的前 60 秒
#>
[CmdletBinding()]
param(
    [int]$Song = 0,
    [int]$Seconds = 0,
    [int]$Countdown = 6,
    [switch]$List
)

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$songDir = Join-Path $here '曲库'

$songs = @(
    [pscustomobject]@{ Id = 1; Name = '白鸽之诗 / Columbina';            File = 'columbina.txt' },
    [pscustomobject]@{ Id = 2; Name = 'Merry Christmas, Mr. Lawrence';  File = 'lawrence.txt' },
    [pscustomobject]@{ Id = 3; Name = 'Ahead of us';                    File = 'ahead.txt' },
    [pscustomobject]@{ Id = 4; Name = '心似烟火绊（阿藤芳史 · 原琴谱）';   File = 'xinsi.txt' },
    [pscustomobject]@{ Id = 5; Name = 'Night Cruising（1分38秒）';       File = 'night.txt' },
    [pscustomobject]@{ Id = 6; Name = '未闻花名（Animenz secret base）';         File = 'anohana.txt' },
    [pscustomobject]@{ Id = 7; Name = '诀别书（另一个 MIDI 版 · 对比用）'; File = 'jbs2.txt' },
    [pscustomobject]@{ Id = 8; Name = '春日影（原琴）';                    File = 'spring.txt' },
    [pscustomobject]@{ Id = 9; Name = 'Flower Dance（原琴完美版）';        File = 'flower.txt' },
    [pscustomobject]@{ Id = 10; Name = '使一颗心免于哀伤（星铁 2.0）';      File = 'astar.txt' },
    [pscustomobject]@{ Id = 11; Name = '我怀念的（原琴）';                  File = 'wode.txt' },
    [pscustomobject]@{ Id = 12; Name = '让风告诉你（原琴完美版）';          File = 'rangfeng.txt' },
    [pscustomobject]@{ Id = 13; Name = 'Luvsic';                                File = 'luvsic.txt' }
    [pscustomobject]@{ Id = 14; Name = '真夜中のドア Stay With Me（原琴）';       File = 'mayonaka.txt' }
    [pscustomobject]@{ Id = 15; Name = '侧脸（于果 · 原琴）';                    File = 'celian.txt' },
    [pscustomobject]@{ Id = 16; Name = 'the truth that you leave（风物之琴）'; File = 'truth.txt' },
    [pscustomobject]@{ Id = 17; Name = '夜、萤火虫和你（AniFace · 原琴）';    File = 'yefirefly.txt' },
    [pscustomobject]@{ Id = 18; Name = '在银河中孤独摇摆（原琴谱）';        File = 'galaxy.txt' }
    [pscustomobject]@{ Id = 19; Name = '伴月同眠（HOYO-MiX · 原琴）';       File = 'moon.txt' }
    [pscustomobject]@{ Id = 20; Name = '不眠之夜（完美原琴版 · 无黑键）';   File = 'sleepless.txt' }
)

# 自动转的歌：convert_song.py 会往 songs.json 里登记，这里按文件名去重追加
$extraFile = Join-Path $songDir 'songs.json'
if (Test-Path -LiteralPath $extraFile) {
    try {
        $extra = Get-Content -LiteralPath $extraFile -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($e in @($extra)) {
            if (-not $e -or -not $e.file) { continue }
            if ($songs | Where-Object { $_.File -eq [string]$e.file }) { continue }
            $songs += [pscustomobject]@{ Id = [int]$e.id; Name = [string]$e.name; File = [string]$e.file }
        }
    } catch {
        Write-Host '[提示] songs.json 读取失败，已忽略。' -ForegroundColor DarkYellow
    }
}

Write-Host ''
Write-Host '===== 原神 · 风物之诗琴 点歌台 =====' -ForegroundColor Cyan
foreach ($s in $songs) {
    $path = Join-Path $songDir $s.File
    $mark = if (Test-Path $path) { '[OK]' } else { '[--]' }
    Write-Host ("  {0} [{1}] {2}  ({3})" -f $mark, $s.Id, $s.Name, $s.File)
}
Write-Host ''

if ($List) { return }
if ($Song -le 0) {
    $Song = [int](Read-Host '选哪一首（输入编号）')
}
$sel = $songs | Where-Object { $_.Id -eq $Song } | Select-Object -First 1
if (-not $sel) { Write-Host '没有这个编号。' -ForegroundColor Red; return }

$file = Join-Path $songDir $sel.File
if (-not (Test-Path $file)) { Write-Host ("找不到时间轴文件：{0}" -f $file) -ForegroundColor Red; return }

$player = Join-Path $here 'play_timeline.ps1'
$p = @{ File = $file; Countdown = $Countdown; HoldMs = 40; FocusGame = $true }
if ($Seconds -gt 0) { $p['ToMs'] = $Seconds * 1000 }

Write-Host ''
Write-Host ("即将演奏：{0}" -f $sel.Name) -ForegroundColor Green
Write-Host '>>> 先在游戏里按 F 打开风物之诗琴，然后什么都别碰 <<<' -ForegroundColor Yellow
try {
    & $player @p
} catch {
    Write-Host ''
    Write-Host ('[出错] ' + $_.Exception.Message) -ForegroundColor Red
    Write-Host ''
    Write-Host '按回车关闭这个窗口…'
    Read-Host | Out-Null
}
