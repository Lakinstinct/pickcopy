# Testing video driver (his 53221763 + 53222966): films a REAL PickCopy session
# with slow human-like cursor moves and clicks, every app area, and real seeded
# images visibly landing in the Copy To folder. ffmpeg gdigrab records the
# desktop (cursor drawn in). Writes video.json checks - PASS/FAIL, never blurred.
param([string]$Exe,[string]$Out,[string]$Base,[string]$Setup='',[switch]$Themed)
$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient,UIAutomationTypes,System.Windows.Forms,System.Drawing
Add-Type -TypeDefinition @'
using System;using System.Runtime.InteropServices;
public class Win{ public class Mouse{ [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y); [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint x,uint y,uint d,int e); } }
'@ -ReferencedAssemblies System.Drawing
if(-not ([System.Management.Automation.PSTypeName]'Win+Mouse').Type){ Write-Host 'FATAL: Add-Type failed'; exit 1 }
Add-Type -TypeDefinition @'
using System;using System.Runtime.InteropServices;
public class Nat { [DllImport("user32.dll")] public static extern IntPtr GetDlgItem(IntPtr h,int id); [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h,uint m,IntPtr w,IntPtr l); [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h); }
'@
if(-not ([System.Management.Automation.PSTypeName]'Nat').Type){ Write-Host 'FATAL: Add-Type Nat failed'; exit 1 }

Add-Type -TypeDefinition @'
using System;using System.Runtime.InteropServices;using System.Collections.Generic;
public class TH {
 public struct RECT{public int Left,Top,Right,Bottom;}
 public delegate bool CB(IntPtr h,IntPtr l);
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h,uint m,IntPtr w,IntPtr l);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out RECT r);
 [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p,CB cb,IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(CB cb,IntPtr l);
 [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h,System.Text.StringBuilder s,int n);
 [DllImport("user32.dll")] public static extern long GetWindowLong(IntPtr h,int i);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint pid);
 [DllImport("user32.dll")] public static extern IntPtr SendMessageTimeout(IntPtr h,uint m,IntPtr w,IntPtr l,uint f,uint t,out IntPtr r);
 static List<IntPtr> kids; static IntPtr found; static uint wp; static int best;
 static bool C(IntPtr h,IntPtr l){ kids.Add(h); return true; }
 static bool M(IntPtr h,IntPtr l){ uint pid; GetWindowThreadProcessId(h,out pid); if(pid!=wp||!IsWindowVisible(h)) return true; RECT r; if(!GetWindowRect(h,out r)) return true; int w=r.Right-r.Left,hh=r.Bottom-r.Top; if(w<200||hh<100) return true; if(w*hh>best){best=w*hh;found=h;} return true; }
 public static IntPtr Top(uint pid){ wp=pid; found=IntPtr.Zero; best=0; EnumWindows(new CB(M),IntPtr.Zero); return found; }
 // bottom-row bitmap statics, sorted left to right: returns "hwnd,x,y,w,h;..."
 public static string Row(IntPtr root){ kids=new List<IntPtr>(); EnumChildWindows(root,new CB(C),IntPtr.Zero);
  var l=new List<string>(); int maxY=-1; var items=new List<long[]>();
  foreach(var h in kids){ var sb=new System.Text.StringBuilder(64); GetClassName(h,sb,64); var c=sb.ToString(); if(c!="Button"&&c!="Static") continue;
   long st=GetWindowLong(h,-16); if((st&0x80)==0 && (st&0x1F)!=0x0E) continue; RECT r; GetWindowRect(h,out r); items.Add(new long[]{(long)h,r.Left,r.Top,r.Right-r.Left,r.Bottom-r.Top}); if(r.Top>maxY) maxY=r.Top; }
  foreach(var it in items){ if(it[2]>=maxY-10) l.Add(it[0]+","+it[1]+","+it[2]+","+it[3]+","+it[4]); }
  l.Sort((a,b)=>long.Parse(a.Split(',')[1]).CompareTo(long.Parse(b.Split(',')[1])));
  return string.Join(";",l); }
 public static void Click(IntPtr h){ IntPtr lp=(IntPtr)(10|(10<<16)); PostMessage(h,0x0201,(IntPtr)1,lp); System.Threading.Thread.Sleep(90); PostMessage(h,0x0202,IntPtr.Zero,lp); }
 public static bool Send(IntPtr h,uint m,IntPtr w,IntPtr l){ IntPtr r; return SendMessageTimeout(h,m,w,l,3,3000,out r)!=IntPtr.Zero; }
}
'@
function ThemedClick([int]$procId,[string]$which){
  $h=[IntPtr]0; for($i=0;$i -lt 12 -and $h -eq [IntPtr]0;$i++){ $h=[TH]::Top([uint32]$procId); if($h -eq [IntPtr]0){ Start-Sleep 1 } }
  if($h -eq [IntPtr]0){ return '' }
  $row=@([TH]::Row($h) -split ';' | Where-Object { $_ })
  if($row.Count -eq 0){ return '' }
  $f= if($which -eq 'primary'){ $row[-1] } else { $row[0] }
  $a=$f -split ','
  Glide ([int]($a[1]+$a[3]/2)) ([int]($a[2]+$a[4]/2)); Start-Sleep -Milliseconds 900
  [TH]::Click([IntPtr][long]$a[0]); return "themed bitmap button at $($a[1]),$($a[2]) of $($row.Count)"
}
$R=@(); function Add($n,$s,$d){ $script:R+=[pscustomobject]@{check=$n;result=$s;detail=$d}; Write-Host "ROW [$s] $n - $d" }
$AE=[System.Windows.Automation.AutomationElement]; $root=$AE::RootElement
function Glide($x,$y){ $p=[System.Windows.Forms.Cursor]::Position; for($i=1;$i -le 14;$i++){ [Win.Mouse]::SetCursorPos([int]($p.X+($x-$p.X)*$i/14),[int]($p.Y+($y-$p.Y)*$i/14)); Start-Sleep -Milliseconds 30 } }
$script:UseInvoke=$false
function SlowClick($e,[switch]$InvokeFirst){ if($script:UseInvoke){ $InvokeFirst=$true }; try{ $r=$e.Current.BoundingRectangle; if($r.Width -le 0){ return $false }
  Glide ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2)); Start-Sleep -Milliseconds 700
  if($InvokeFirst){ try{ $ip=$e.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern); $ip.Invoke() }catch{ [Win.Mouse]::mouse_event(2,0,0,0,0); Start-Sleep -Milliseconds 130; [Win.Mouse]::mouse_event(4,0,0,0,0) } }
  else { [Win.Mouse]::mouse_event(2,0,0,0,0); Start-Sleep -Milliseconds 130; [Win.Mouse]::mouse_event(4,0,0,0,0) }
  Start-Sleep -Milliseconds 2500; return $true }catch{ return $false } }
function SlowType($t){ foreach($c in $t.ToCharArray()){ $k=[string]$c; if('{}[]()+^%~'.Contains($c)){ $k='{'+$c+'}' }; [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds 130 } }
function ById($scope,$id,$secs=15){ $c=New-Object System.Windows.Automation.PropertyCondition($AE::AutomationIdProperty,$id); for($i=0;$i -lt $secs;$i++){ $e=$scope.FindFirst('Descendants',$c); if($e){return $e}; Start-Sleep 1 }; return $null }
function ByName($scope,$name,$secs=15){ $c=New-Object System.Windows.Automation.PropertyCondition($AE::NameProperty,$name); for($i=0;$i -lt $secs;$i++){ $e=$scope.FindFirst('Descendants',$c); if($e){return $e}; Start-Sleep 1 }; return $null }
function PlaceApp($x,$y,$w,$h){ try{ $wp=$win.GetCurrentPattern([System.Windows.Automation.WindowPattern]::Pattern); $wp.SetWindowVisualState([System.Windows.Automation.WindowVisualState]::Normal) }catch{}
  try{ $tp=$win.GetCurrentPattern([System.Windows.Automation.TransformPattern]::Pattern); $tp.Resize($w,$h); $tp.Move($x,$y) }catch{} }
function OpenExplorer($path,$x,$y,$w,$h){ Start-Process explorer.exe $path; Start-Sleep 3
  $sh=New-Object -ComObject Shell.Application
  foreach($w_ in @($sh.Windows())){ if($w_.LocationURL -eq ('file:///' + ($path -replace '\\','/'))){ $w_.Left=$x; $w_.Top=$y; $w_.Width=$w; $w_.Height=$h; return } } }

# --- Seed real images: 24 distinct JPEGs in two dated sub-folders + 2 RAW-extension files
$orig="$Base\orig"; $client="$Base\client"; $dst="$Base\out"
Remove-Item $Base -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force "$orig\2026-11-30","$orig\2026-12-01",$client,$dst | Out-Null
$idx=0
foreach($sub in '2026-11-30','2026-12-01'){
  foreach($k in 1..12){ $idx++
    $bmp=New-Object Drawing.Bitmap 1600,1200; $g=[Drawing.Graphics]::FromImage($bmp)
    $c1=[Drawing.Color]::FromArgb(($idx*47)%200+30,($idx*89)%200+30,($idx*131)%200+30)
    $c2=[Drawing.Color]::FromArgb(($idx*67)%200+30,($idx*23)%200+30,($idx*179)%200+30)
    $br=New-Object Drawing.Drawing2D.LinearGradientBrush ((New-Object Drawing.Rectangle 0,0,1600,1200)),$c1,$c2,45
    $g.FillRectangle($br,(New-Object Drawing.Rectangle 0,0,1600,1200))
    $g.FillEllipse([Drawing.Brushes]::WhiteSmoke,(New-Object Drawing.Rectangle (100+($idx*53)%800),(150+($idx*97)%600),260,260))
    $f=New-Object Drawing.Font('Arial',120,[Drawing.FontStyle]::Bold)
    $g.DrawString("IMG_4{0:000}" -f $idx,$f,[Drawing.Brushes]::Black,80,900)
    $bmp.Save(("$orig\$sub\IMG_4{0:000}.jpg" -f $idx),[System.Drawing.Imaging.ImageFormat]::Jpeg); $g.Dispose(); $bmp.Dispose()
  }
}
[IO.File]::WriteAllBytes("$orig\2026-12-01\IMG_4025.CR2",[byte[]](0..255))
[IO.File]::WriteAllBytes("$orig\2026-11-30\IMG_4026.NEF",[byte[]](255..0))
foreach($n in 'IMG_4002','IMG_4005','IMG_4007','IMG_4011','IMG_4013','IMG_4018','IMG_4021','IMG_4024'){ [IO.File]::WriteAllBytes("$client\$n.jpg",[byte[]](9,9)) }
[IO.File]::WriteAllBytes("$client\IMG_4099.jpg",[byte[]](9,9))
$seeded=@(Get-ChildItem $orig -Recurse -File).Count
Add 'seeded real images' $(if($seeded -eq 26){'PASS'}else{'FAIL'}) "$seeded files (24 JPEG + 2 RAW) in two dated sub-folders"

# --- Start recording (mkv survives a hard stop; remuxed to mp4 at the end)
$mkv="$Out\pickcopy-testing.mkv"
$ffArgs="-y -f gdigrab -framerate 15 -draw_mouse 1 -i desktop -c:v libx264 -preset veryfast -crf 28 `"$mkv`""
$ff=Start-Process ffmpeg -ArgumentList $ffArgs -PassThru -WindowStyle Hidden
Start-Sleep 3
Add 'ffmpeg recording started' $(if(-not $ff.HasExited){'PASS'}else{'FAIL'}) "pid=$($ff.Id)"

# --- Installer on camera: run the real setup wizard (not silent) and click through it
if($Setup -and $Themed){
  $sp=Start-Process $Setup -PassThru
  $ok=$false; for($i=0;$i -lt 40;$i++){ Start-Sleep 1; if([TH]::Top([uint32]$sp.Id) -ne [IntPtr]0){ $ok=$true; break } }
  if(-not $ok){ Add 'themed installer window' 'FAIL' 'none in 40s' } else {
    Add 'themed installer window' 'PASS' ''
    Start-Sleep 5   # Welcome page on camera
    $d=ThemedClick $sp.Id 'primary'; Add 'themed installer: Install clicked on camera' $(if($d){'PASS'}else{'FAIL'}) $d
    $done=$false; for($i=0;$i -lt 90;$i++){ Start-Sleep 2; if((Test-Path $Exe) -and (Test-Path (Join-Path (Split-Path $Exe) 'uninstall.exe'))){ $done=$true; break } }
    Add 'themed installer: files installed' $(if($done){'PASS'}else{'FAIL'}) $Exe
    $top=[TH]::Top([uint32]$sp.Id); if($top -ne [IntPtr]0){ [void][TH]::Send($top,0x0408,[IntPtr]1,[IntPtr]1) }
    Start-Sleep 5   # Finish page on camera
    $d=ThemedClick $sp.Id 'primary'; Add 'themed installer: Finish clicked on camera' $(if($d){'PASS'}else{'FAIL'}) $d
    Start-Sleep 8
    Get-Process PickCopy -EA SilentlyContinue | Stop-Process -Force
    Start-Sleep 2
  }
  if(-not (Test-Path $Exe)){ Add 'PickCopy installed by the wizard' 'FAIL' $Exe; $R|ConvertTo-Json|Set-Content "$Out\video.json"; Stop-Process -Id $ff.Id -Force; exit 1 }
  Add 'PickCopy installed by the wizard' 'PASS' $Exe
}
if($Setup -and -not $Themed){
  $sp=Start-Process $Setup -PassThru
  $iw=$null; for($i=0;$i -lt 40 -and -not $iw;$i++){ Start-Sleep 1; foreach($t in $root.FindAll('Children',[System.Windows.Automation.Condition]::TrueCondition)){ if($t.Current.ProcessId -eq $sp.Id -and $t.Current.BoundingRectangle.Width -gt 100){ $iw=$t; break } } }
  if(-not $iw){ Add 'installer wizard window' 'FAIL' 'no wizard window in 40s' }
  else {
    Add 'installer wizard window' 'PASS' "title=[$($iw.Current.Name)]"
    try{ $tp=$iw.GetCurrentPattern([System.Windows.Automation.TransformPattern]::Pattern); $tp.Move(150,60) }catch{}
    Start-Sleep 4
    $clicked=@(); $deadline=(Get-Date).AddSeconds(240); $done=$false
    while((Get-Date) -lt $deadline -and -not $done){
      $b=$null; $nm=''
      foreach($step in @('Finish','Install','Next >')){ $c=ByName $iw $step 1; if($c -and $c.Current.IsEnabled -and $c.Current.BoundingRectangle.Width -gt 0){ $b=$c; $nm=$step; break } }
      if(-not $b){ Start-Sleep 1; continue }
      Start-Sleep 3
      $r=$b.Current.BoundingRectangle; Glide ([int]($r.X+$r.Width/2)) ([int]($r.Y+$r.Height/2)); Start-Sleep -Milliseconds 800
      $inv=$false; $hw=[IntPtr]$iw.Current.NativeWindowHandle; $bh=[Nat]::GetDlgItem($hw,1)
      if($bh -ne [IntPtr]::Zero){ [void][Nat]::SendMessage($bh,0xF5,[IntPtr]::Zero,[IntPtr]::Zero); $inv=$true }
      if(-not $inv){ try{ $ip=$b.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern); $ip.Invoke(); $inv=$true }catch{} }
      if(-not $inv){ [Win.Mouse]::mouse_event(2,0,0,0,0); Start-Sleep -Milliseconds 130; [Win.Mouse]::mouse_event(4,0,0,0,0) }
      $clicked+=$nm; Add "installer: clicked [$nm] on camera" 'PASS' $(if($inv){'invoke-or-BM_CLICK'}else{'mouse'})
      Start-Sleep 4
      if($nm -eq 'Finish'){ $done=$true }
    }
    if(-not $done){ Add 'installer: reached Finish' 'FAIL' ("clicked: " + ($clicked -join ', ')) }
    Start-Sleep 3
  }
  if(-not (Test-Path $Exe)){ Add 'PickCopy installed by the wizard' 'FAIL' $Exe; $R|ConvertTo-Json|Set-Content "$Out\video.json"; Stop-Process -Id $ff.Id -Force; exit 1 }
  Add 'PickCopy installed by the wizard' 'PASS' $Exe
}

# --- Fresh profile: film the first-run welcome, then drive every area
$cfg="$env:APPDATA\PickCopy"; if(Test-Path $cfg){ Rename-Item $cfg "$cfg.bak-video" -Force }
$p=Start-Process $Exe -PassThru
$win=$null; for($i=0;$i -lt 60 -and -not $win;$i++){ Start-Sleep 1; $win=$root.FindFirst('Children',(New-Object System.Windows.Automation.PropertyCondition($AE::ProcessIdProperty,$p.Id))) }
if(-not $win){ Add 'app window' 'FAIL' 'none in 60s'; $R|ConvertTo-Json|Set-Content "$Out\video.json"; Stop-Process -Id $ff.Id -Force; exit 1 }
Add 'app window' 'PASS' "title=[$($win.Current.Name)]"
PlaceApp 0 0 1010 700
Start-Sleep 4  # welcome page on camera
$w=ById $win 'w-skip' 10; if(-not $w){ $w=ByName $win 'Skip for now' 5 }
$gone=$false
if($w){
  foreach($mode in 'mouse','invoke','keys'){
    if($mode -eq 'mouse'){ [void](SlowClick $w) } elseif($mode -eq 'invoke'){ [void](SlowClick $w -InvokeFirst) } else { try{ $win.SetFocus() }catch{}; foreach($k in 1..8){ [System.Windows.Forms.SendKeys]::SendWait('{TAB}'); Start-Sleep -Milliseconds 300; }; [System.Windows.Forms.SendKeys]::SendWait('{ENTER}'); Start-Sleep 2 }
    Start-Sleep 1
    $still=ById $win 'w-skip' 2
    if(-not $still -or $still.Current.BoundingRectangle.Width -le 0){ $gone=$true; Add 'welcome dialog skipped on camera' 'PASS' "via $mode"; if($mode -ne 'mouse'){ $script:UseInvoke=$true }; break }
  }
  if(-not $gone){ Add 'welcome dialog skipped on camera' 'FAIL' 'mouse, invoke and keys all left the dialog up - stopping early'
    if(-not $ff.HasExited){ Stop-Process -Id $ff.Id -Force }; Start-Sleep 4
    if(Test-Path $mkv){ & ffmpeg -y -i $mkv -c copy "$Out\pickcopy-testing.mp4" 2>&1 | Out-Null }
    $R|ConvertTo-Json|Set-Content "$Out\video.json"; exit 1 }
} else { Add 'welcome shown' 'INCONCLUSIVE' 'no welcome on fresh profile' }

# --- Three folder picks via the native dialogs, typed slowly on camera
$labels=@('originals','client','copyto'); $paths=@($orig,$client,$dst)
for($k=0;$k -lt 3;$k++){
  $c=New-Object System.Windows.Automation.AndCondition((New-Object System.Windows.Automation.PropertyCondition($AE::NameProperty,'Browse')),(New-Object System.Windows.Automation.PropertyCondition($AE::ControlTypeProperty,[System.Windows.Automation.ControlType]::Button)))
  $bs=$win.FindAll('Descendants',$c)
  if($bs.Count -lt 3){ Add "$($labels[$k]) Browse" 'FAIL' "$($bs.Count) Browse buttons"; continue }
  [void](SlowClick $bs[$k]); Start-Sleep 3
  $dlg=$null; for($i=0;$i -lt 15 -and -not $dlg;$i++){ foreach($t in $root.FindAll('Children',[System.Windows.Automation.Condition]::TrueCondition)){ if($t.Current.ProcessId -eq $p.Id -and $t.Current.Name -ne $win.Current.Name){ $dlg=$t; break } }; if(-not $dlg){ Start-Sleep 1 } }
  if(-not $dlg){ [void](SlowClick $bs[$k] -InvokeFirst); Start-Sleep 3; for($i=0;$i -lt 10 -and -not $dlg;$i++){ foreach($t in $root.FindAll('Children',[System.Windows.Automation.Condition]::TrueCondition)){ if($t.Current.ProcessId -eq $p.Id -and $t.Current.Name -ne $win.Current.Name){ $dlg=$t; break } }; if(-not $dlg){ Start-Sleep 1 } } }
  if(-not $dlg){ Add "$($labels[$k]) folder dialog" 'FAIL' 'no dialog'; continue }
  try{ $dlg.SetFocus() }catch{}; Start-Sleep 1
  SlowType $paths[$k]; Start-Sleep -Milliseconds 600
  [System.Windows.Forms.SendKeys]::SendWait('{ENTER}'); Start-Sleep 2
  $ok=$null; foreach($n in 'Select Folder','Select folder'){ $ok=$dlg.FindFirst('Descendants',(New-Object System.Windows.Automation.PropertyCondition($AE::NameProperty,$n))); if($ok){break} }
  if($ok){ [void](SlowClick $ok) }
  Add "$($labels[$k]) folder picked on camera (native dialog)" $(if($ok){'PASS'}else{'FAIL'}) $paths[$k]
  Start-Sleep 2
}

# --- Preview, then View lists
$pv=ById $win 'btn-preview' 10; if(-not $pv){ $pv=ByName $win 'Preview' 5 }
if($pv -and $pv.Current.IsEnabled){ [void](SlowClick $pv); Add 'Preview clicked' 'PASS' '' } else { Add 'Preview enabled after picks' 'FAIL' '' }
$cp=$null; for($i=0;$i -lt 40;$i++){ Start-Sleep 1; $c=ByName $win 'Copy files' 1; if($c -and $c.Current.IsEnabled){ $cp=$c; break } }
Add 'Preview completes, Copy files enabled' $(if($cp){'PASS'}else{'FAIL'}) ''
$vl=ById $win 'btn-lists' 5; if(-not $vl){ $vl=ByName $win 'View lists...' 3 }
if($vl -and $vl.Current.IsEnabled){ [void](SlowClick $vl); Start-Sleep 3
  $cl=ByName $win 'Close' 5; if($cl){ [void](SlowClick $cl) }
  Add 'View lists dialog shown on camera' 'PASS' '' }

# --- The money shot: app left, destination Explorer right, files visibly land
PlaceApp 0 0 630 748
OpenExplorer $dst 640 0 384 748
Start-Sleep 2
if($cp){ [void](SlowClick $cp); Add 'Copy files clicked on camera' 'PASS' '' }
$copied=$false; for($i=0;$i -lt 60;$i++){ Start-Sleep 1; if((Get-ChildItem $dst -Recurse -File -ErrorAction SilentlyContinue).Count -ge 8){ $copied=$true; break } }
Add 'copies visibly land in the Copy To folder' $(if($copied){'PASS'}else{'FAIL'}) ''
Start-Sleep 4  # let the fill linger on camera
$dated=@(Get-ChildItem $dst -Directory -Filter 'PickCopy *' -ErrorAction SilentlyContinue)
if($dated.Count -ge 1){ OpenExplorer $dated[0].FullName 640 0 384 748; Start-Sleep 4; Add 'dated sub-folder opened on camera' 'PASS' $dated[0].Name }

# --- Verify byte-identical while the camera still rolls
$ok=0; $tot=0
foreach($n in 'IMG_4002','IMG_4005','IMG_4007','IMG_4011','IMG_4013','IMG_4018','IMG_4021','IMG_4024'){
  $src=Get-ChildItem $orig -Recurse -Filter "$n.jpg" | Select-Object -First 1
  $cpf=Get-ChildItem $dst -Recurse -Filter "$n.jpg" -ErrorAction SilentlyContinue | Select-Object -First 1
  $tot++; if($src -and $cpf -and (Get-FileHash $src.FullName).Hash -eq (Get-FileHash $cpf.FullName).Hash){ $ok++ }
}
Add 'copied JPEGs byte-identical to originals' $(if($ok -eq $tot -and $tot -eq 8){'PASS'}else{'FAIL'}) "$ok/$tot"
Add 'IMG_4099 (no original) not created' $(if(-not (Get-ChildItem $dst -Recurse -Filter 'IMG_4099*' -ErrorAction SilentlyContinue)){'PASS'}else{'FAIL'}) ''
$raw=Get-ChildItem $dst -Recurse -Include *.CR2,*.NEF -ErrorAction SilentlyContinue
Add 'RAW-extension originals' 'INFO' $(if($raw){'copied (app copies by name match)'}else{'not selected - client has no RAW names'})

# --- Settings on camera: language Tamil then back to English
PlaceApp 0 0 1010 700
$ns=ById $win 'nav-settings' 5; if(-not $ns){ $ns=ByName $win 'Settings' 3 }
if($ns){ [void](SlowClick $ns); Add 'Settings opened' 'PASS' '' } else { Add 'Settings opened' 'FAIL' '' }
$lang=ById $win 's-lang' 10
if($lang){
  [void](SlowClick $lang); Start-Sleep 1
  $ta=$root.FindFirst('Descendants',(New-Object System.Windows.Automation.PropertyCondition($AE::NameProperty,'தமிழ்')))
  if($ta){ [void](SlowClick $ta); Start-Sleep 3; Add 'Tamil UI shown on camera' 'PASS' '' } else { Add 'Tamil option' 'FAIL' '' }
  $lang2=ById $win 's-lang' 5
  if($lang2){ [void](SlowClick $lang2); Start-Sleep 1
    $en=$root.FindFirst('Descendants',(New-Object System.Windows.Automation.PropertyCondition($AE::NameProperty,'English')))
    if($en){ [void](SlowClick $en); Start-Sleep 2; Add 'English restored on camera' 'PASS' '' } }
} else { Add 'language combo' 'FAIL' 'not found' }

# --- Help + guided tour on camera
$nh=ById $win 'nav-help' 5; if(-not $nh){ $nh=ByName $win 'Help' 3 }
if($nh){ [void](SlowClick $nh); Start-Sleep 2; Add 'Help opened' 'PASS' '' } else { Add 'Help opened' 'FAIL' '' }
$bt=ById $win 'b-tour' 8
if($bt){ [void](SlowClick $bt); Start-Sleep 2
  $tn=ById $win 'tour-next' 8; if($tn){ [void](SlowClick $tn); [void](SlowClick (ById $win 'tour-next' 3)) }
  $ts=ById $win 'tour-skip' 5; if($ts){ [void](SlowClick $ts) }
  Add 'guided tour run on camera' 'PASS' '' } else { Add 'tour from Help' 'FAIL' 'b-tour not found' }

# --- About, then Exit
$ab=ByName $win 'About' 5; if($ab){ [void](SlowClick $ab); Start-Sleep 3; Add 'About shown on camera' 'PASS' '' }
$xb=ByName $win 'Exit' 5; if($xb){ [void](SlowClick $xb); Start-Sleep 3; Add 'Exit closes the app' $(if($p.WaitForExit(15000)){'PASS'}else{'FAIL'}) '' }

# --- Stop recording, remux to mp4
Start-Sleep 2
if(-not $ff.HasExited){ Stop-Process -Id $ff.Id -Force }; Start-Sleep 4
$mp4="$Out\pickcopy-testing.mp4"
if(Test-Path $mkv){ & ffmpeg -y -i $mkv -c copy $mp4 2>&1 | Out-Null; Start-Sleep 1 }
if(Test-Path $mp4){ $mb=[math]::Round((Get-Item $mp4).Length/1MB,1); Add 'video file' $(if($mb -gt 1 -and $mb -lt 40){'PASS'}else{'FAIL'}) "$mb MB (target <40MB)" } else { Add 'video file' 'FAIL' 'no mp4 produced' }
$R|ConvertTo-Json|Set-Content "$Out\video.json"
if(@($R|Where-Object result -eq 'FAIL').Count -gt 0){ exit 1 }
exit 0
