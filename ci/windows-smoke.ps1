$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public struct Pnt { public int X; public int Y; }
public class WinApi {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, int e);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref Pnt p);
  public static void Click(IntPtr h, int x, int y) {
    Pnt p = new Pnt(); p.X = x; p.Y = y;
    ClientToScreen(h, ref p);
    SetCursorPos(p.X, p.Y);
    System.Threading.Thread.Sleep(250);
    mouse_event(0x0002, 0, 0, 0, 0);
    System.Threading.Thread.Sleep(140);
    mouse_event(0x0004, 0, 0, 0, 0);
  }
}
"@

$repo = (Get-Location).Path
New-Item -ItemType Directory -Force (Join-Path $repo 'shots') | Out-Null

function Save-Shot([string]$name) {
  $vs = [System.Windows.Forms.SystemInformation]::VirtualScreen
  $bmp = New-Object System.Drawing.Bitmap $vs.Width, $vs.Height
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($vs.Location, [System.Drawing.Point]::Empty, $bmp.Size)
  $path = Join-Path $repo ("shots/" + $name)
  $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose(); $bmp.Dispose()
  Write-Host "saved $path ($([math]::Round((Get-Item $path).Length/1KB)) KB)"
}

$exe = Get-ChildItem electron/dist/*.exe | Select-Object -First 1
if (-not $exe) { throw 'no exe produced' }
Write-Host "EXE: $($exe.Name)  $([math]::Round($exe.Length/1MB,1)) MB  $($exe.FullName)"

$launcher = Start-Process -FilePath $exe.FullName -PassThru
Write-Host "launcher pid $($launcher.Id)"

$deadline = (Get-Date).AddSeconds(120)
$proc = $null
while ((Get-Date) -lt $deadline) {
  Start-Sleep -Seconds 3
  $proc = Get-Process -Name RawiValley -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
  if ($proc) { break }
}
if (-not $proc) {
  Write-Host '=== processes ==='
  Get-Process | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object Name, Id, MainWindowTitle | Format-Table -AutoSize
  Save-Shot 'windows_0_no_window.png'
  throw 'app window did not appear'
}

$h = $proc.MainWindowHandle
Write-Host "app window: $($proc.ProcessName) pid=$($proc.Id) title='$($proc.MainWindowTitle)' handle=$h"

[WinApi]::ShowWindow($h, 9) | Out-Null
[WinApi]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Seconds 12
Save-Shot 'windows_1_shelf.png'

# click the "افتح" button of a book card (fractions of the 1280x720 client area)
[WinApi]::Click($h, 1117, 554)
Start-Sleep -Seconds 4
Save-Shot 'windows_2_after_book.png'

# click the "ابدأ" badge on chapter 1
[WinApi]::Click($h, 1143, 230)
Start-Sleep -Seconds 6
Save-Shot 'windows_3_stage.png'

Start-Sleep -Seconds 10
Save-Shot 'windows_4_stage_later.png'

# exercise the three HUD buttons: ضربة / مهارة / استدعاء
[WinApi]::Click($h, 551, 662)
Start-Sleep -Seconds 2
[WinApi]::Click($h, 639, 662)
Start-Sleep -Seconds 2
[WinApi]::Click($h, 727, 662)
Start-Sleep -Seconds 2
Save-Shot 'windows_5_buttons.png'

Write-Host 'smoke test done'
