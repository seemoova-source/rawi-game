$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public struct Pnt { public int X; public int Y; }
public struct Rect { public int left; public int top; public int right; public int bottom; }
public class WinApi {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, int e);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref Pnt p);
  [DllImport("user32.dll")] static extern bool GetClientRect(IntPtr h, out Rect p);
  [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc cb, IntPtr extra);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern int GetWindowTextW(IntPtr h, System.Text.StringBuilder s, int max);
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out Rect p);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  public delegate bool EnumProc(IntPtr h, IntPtr extra);
  public static IntPtr FindWindow(uint pid, int minWidth, int minHeight) {
    IntPtr found = IntPtr.Zero;
    EnumWindows((h, extra) => {
      uint p; GetWindowThreadProcessId(h, out p);
      if (p != pid || !IsWindowVisible(h)) return true;
      Rect r; GetWindowRect(h, out r);
      if ((r.right - r.left) >= minWidth && (r.bottom - r.top) >= minHeight) { found = h; return false; }
      return true;
    }, IntPtr.Zero);
    return found;
  }
  public static string Title(IntPtr h) {
    var sb = new System.Text.StringBuilder(512);
    GetWindowTextW(h, sb, 512);
    return sb.ToString();
  }
  public static string ClientSize(IntPtr h) {
    Rect p; GetClientRect(h, out p);
    return (p.right - p.left) + "x" + (p.bottom - p.top);
  }
  public static void Click(IntPtr h, int x, int y) {
    Pnt p = new Pnt(); p.X = x; p.Y = y;
    ClientToScreen(h, ref p);
    SetCursorPos(p.X, p.Y);
    System.Threading.Thread.Sleep(250);
    mouse_event(0x0002, 0, 0, 0, 0);
    System.Threading.Thread.Sleep(140);
    mouse_event(0x0004, 0, 0, 0, 0);
  }
  public static void Key(ushort code) {
    keybd_event((byte)code, 0, 0, UIntPtr.Zero);
    System.Threading.Thread.Sleep(60);
    keybd_event((byte)code, 0, 2, UIntPtr.Zero);
  }
  [DllImport("user32.dll")] static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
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
  Write-Host "saved $name"
}

$exe = Get-ChildItem electron/dist/*.exe | Select-Object -First 1
if (-not $exe) { throw 'no exe produced' }
Write-Host "EXE: $($exe.Name)  $([math]::Round($exe.Length/1MB,1)) MB"
Write-Host "window size env: $env:RAWIVALLEY_WINDOW"

Start-Process -FilePath $exe.FullName | Out-Null

$deadline = (Get-Date).AddSeconds(150)
$proc = $null
while ((Get-Date) -lt $deadline) {
  Start-Sleep -Seconds 3
  $proc = Get-Process -Name RawiValley -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
  if ($proc) { break }
}
if (-not $proc) { throw 'app window did not appear' }

$h = [WinApi]::FindWindow([uint32]$proc.Id, 800, 400)
if ($h -eq [IntPtr]::Zero) {
  Get-Process -Name RawiValley | Select-Object Id, MainWindowHandle, MainWindowTitle | Format-Table -AutoSize
  throw 'main app window not found'
}
Write-Host "client area: $([WinApi]::ClientSize($h))  title='$([WinApi]::Title($h))'  pid=$($proc.Id)"

[WinApi]::ShowWindow($h, 9) | Out-Null
[WinApi]::SetForegroundWindow($h) | Out-Null
Start-Sleep -Seconds 12
Save-Shot 'windows_1_shelf.png'

# book card "افتح" (rightmost playable book) and chapter 1 "ابدأ" badge,
# calibrated for a 1000x620 client area
[WinApi]::Click($h, 844, 482)
Start-Sleep -Seconds 4
Save-Shot 'windows_2_chapters.png'

[WinApi]::Click($h, 857, 171)
Start-Sleep -Seconds 3
Save-Shot 'windows_3_stage.png'

# HUD buttons: ضربة / مهارة / استدعاء
[WinApi]::Click($h, 413, 556)
Start-Sleep -Milliseconds 700
[WinApi]::Click($h, 501, 556)
Start-Sleep -Milliseconds 700
[WinApi]::Click($h, 589, 556)
Start-Sleep -Seconds 2
Save-Shot 'windows_4_fight.png'

# keyboard controls: space = attack, E = skill
1..4 | ForEach-Object { [WinApi]::Key(0x20); Start-Sleep -Milliseconds 400 }
[WinApi]::Key(0x45)
Start-Sleep -Seconds 2
Save-Shot 'windows_5_fight_later.png'

Write-Host 'smoke test done'
