# 12 V、24 V、48 V 仿真的实时进度：只读结果文件，每 10 秒刷新，按 Ctrl+C 退出。加 -Once 只显示一次
param([switch]$Once)
$d = "$PSScriptRoot/results_3V"; $pic = "$(Split-Path $PSScriptRoot)/all_figures/3V"
# 编号（按计算顺序）和预计秒数
$q = [ordered]@{ '12V_nl_SPWM040'=30;'12V_nl_SPWM090'=30;'12V_nl_SVPWM040'=30;'12V_nl_SVPWM100'=30;'24V_nl_SPWM040'=30;'24V_nl_SPWM090'=30;'24V_nl_SVPWM040'=30;'24V_nl_SVPWM100'=30;'48V_nl_SPWM040'=35;'48V_nl_SPWM090'=35;'48V_nl_SVPWM040'=35;'48V_nl_SVPWM100'=35
 '12V_mot_20Hz'=62;'12V_mot_10Hz'=125;'24V_mot_20Hz'=62;'24V_mot_10Hz'=125;'48V_mot_20Hz'=62;'48V_mot_10Hz'=125;'24V_mot_30Hz'=45;'48V_mot_30Hz'=45;'48V_mot_30Hz_half'=45;'12V_r4p7_SVPWM100'=35;'24V_r4p7_SVPWM100'=35;'48V_r4p7_SVPWM100'=35;'12V_r330_SVPWM050'=35;'24V_r330_SVPWM050'=35;'48V_r330_SVPWM050'=35;'24V_nl_MOTOR30Hz'=50;'12V_mot_5Hz'=250 }
$b = [ordered]@{ '12V_mot_10Hz'=0;'12V_mot_20Hz'=0;'24V_mot_10Hz'=125;'24V_mot_20Hz'=62;'24V_mot_30Hz'=45;'48V_mot_10Hz'=125;'48V_mot_20Hz'=62;'48V_mot_30Hz'=45;'48V_mot_30Hz_half'=45 }
function Name($s) { $v,$k,$m,$x = $s -split '_'; switch ($k) { 'nl' { "$v 空载 " + ($m -replace 'PWM(\d)(\d\d)','PWM，M = $1.$2' -replace 'MOTOR30Hz','电机档 30 Hz') } 'mot' { "$v 电机 $m" + $(if ($x) { '，调制度减半' }) } 'r4p7' { "$v 接 4.7 Ω 电阻" } 'r330' { "$v 接 330 Ω 电阻" } } }
function Rows($p) { if (Test-Path $p) { try { @(Import-Csv $p).id } catch { } } }
function Bar($n, $a, $t, $s, $c) { $a = [Math]::Min($a, $t); $k = [int](20 * $a / $t); Write-Host ('[{0}{1}] {2,2}/{3,-2} {4}{5}' -f ('#' * $k), ('-' * (20 - $k)), $a, $t, $n, $s) -ForegroundColor $c }
do {
    $now = Get-Date; $f = "$d/cases_3V.csv"; $a = @(Rows $f); $a2 = @(Rows "$d/cases_3V_before_calibration.csv"); $g = @(Get-ChildItem "$pic/*.png" -ErrorAction SilentlyContinue).Count
    $todo = @($q.Keys | Where-Object { $_ -notin $a }); $todo2 = @($b.Keys | Where-Object { $b[$_] -and $_ -notin $a2 })
    $r = ($todo | ForEach-Object { $q[$_] } | Measure-Object -Sum).Sum; $e = $now
    if ($todo) { $e = (Get-Item $f).LastWriteTime.AddSeconds($r); $m = $now.AddSeconds([Math]::Max(15, $r - $q[$todo[0]])); if ($e -lt $m) { $e = $m } }
    $e2 = $e.AddSeconds($(if ($todo2.Count -eq 7) { 150 } else { 0 }) + ($todo2 | ForEach-Object { $b[$_] } | Measure-Object -Sum).Sum); $e3 = if ($g -ge 36) { $now } else { $e2.AddMinutes(6) }
    if (-not $Once) { Clear-Host }
    Write-Host "12 V、24 V、48 V 仿真进度  $($now.ToString('HH:mm:ss'))（时间都是估计）"
    if ($todo) { Bar '三种电压的工况' $a.Count 29 ('，约 {0:HH:mm} 完成' -f $e) 'Yellow'; Write-Host "正在算：$(Name $todo[0])" -ForegroundColor Yellow } else { Bar '三种电压的工况' $a.Count 29 '，已完成' 'Green' }
    if ($todo2) { Bar '校准前的电机工况（用来比较）' $a2.Count 7 ('，约 {0:HH:mm} 完成' -f $e2) $(if ($todo) { 'DarkGray' } else { 'Yellow' }); if (-not $todo) { Write-Host "正在算：$(Name $todo2[0])" -ForegroundColor Yellow } } else { Bar '校准前的电机工况（用来比较）' 7 7 '，已完成' 'Green' }
    Write-Host ('图片：已画 {0} 张，约 {1:HH:mm} 全部画完' -f $g, $e3) -ForegroundColor Cyan
    if (Get-CimInstance Win32_Process -Filter "Name='MATLAB.exe'" | Where-Object { $_.CommandLine -match '-batch' }) { Write-Host '状态：正在计算' } else { Write-Host '状态：现在没有后台计算在运行' -ForegroundColor Red }
    if (-not $Once) { Start-Sleep 10 }
} until ($Once)
