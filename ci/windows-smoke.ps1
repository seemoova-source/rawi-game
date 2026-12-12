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
  public static string ClientSize(IntPtr h) {
    Rect p; GetClientRect(h, out p);
    return (p.right - p.left) + "x" + (p.bottom - p.top);
  }
  public static string ClientOrigin(IntPtr h) {
    Pnt p = new Pnt(); p.X = 0; p.Y = 0;
    ClientToScreen(h, ref p);
    return p.X + "," + p.Y;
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
$exe = (Get-ChildItem electron/dist/*.exe | Select-Object -First 1).FullName
Write-Host "EXE: $(Split-Path $exe -Leaf)  $([math]::Round((Get-Item $exe).Length/1MB,1)) MB"

function Desktop {
  return [System.Windows.Forms.SystemInformation]::VirtualScreen
}

function ParkCursor([IntPtr]$h) {
  [WinApi]::Click($h, 2, 2) | Out-Null
  Start-Sleep -Milliseconds 400
}

function Save-WindowShot([IntPtr]$h, [string]$name) {
  ParkCursor $h
  # capture the desktop, then keep only the app's client area so nothing else shows up
  $origin = [WinApi]::ClientOrigin($h).Split(',')
  $size = [WinApi]::ClientSize($h).Split('x')
  $ox = [int]$origin[0]; $oy = [int]$origin[1]
  $cw = [int]$size[0]; $chh = [int]$size[1]
  $screen = Desktop
  $full = New-Object System.Drawing.Bitmap $screen.Width, $screen.Height
  $g = [System.Drawing.Graphics]::FromImage($full)
  $g.CopyFromScreen($screen.Location, [System.Drawing.Point]::Empty, $full.Size)
  $g.Dispose()
  $rect = New-Object System.Drawing.Rectangle $ox, $oy, $cw, $chh
  $crop = $full.Clone($rect, $full.PixelFormat)
  $path = Join-Path $repo ("shots/" + $name)
  $crop.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
  $crop.Dispose(); $full.Dispose()
  Write-Host "saved $name  client ${cw}x${chh}"
  return $path
}

function Start-App {
  Start-Process -FilePath $exe | Out-Null
  $deadline = (Get-Date).AddSeconds(150)
  while ((Get-Date) -lt $deadline) {
    Start-Sleep -Seconds 3
    $p = Get-Process -Name HarbAlRiwayat -ErrorAction SilentlyContinue |
      Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
    if ($p) {
      $h = [WinApi]::FindWindow([uint32]$p.Id, 600, 300)
      if ($h -ne [IntPtr]::Zero) { return @{ proc = $p; hwnd = $h } }
    }
  }
  throw 'app window did not appear'
}

function Stop-App {
  Get-Process -Name HarbAlRiwayat -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
  Start-Sleep -Seconds 3
}

function Find-Gold([string]$png, [string]$mode) {
  $out = python ci/find_gold.py $png $mode 2>&1
  Write-Host "find_gold $mode -> $out"
  $parts = ($out | Select-Object -Last 1).ToString().Trim().Split(' ')
  if ($parts.Count -ne 2) { throw "could not locate the $mode button in $png" }
  return @{ x = [int]$parts[0]; y = [int]$parts[1] }
}

function Run-Flow([string]$label) {
  $app = Start-App
  $h = $app.hwnd
  [WinApi]::ShowWindow($h, 9) | Out-Null
  [WinApi]::SetForegroundWindow($h) | Out-Null
  Start-Sleep -Seconds 12
  $size = [WinApi]::ClientSize($h).Split('x')
  $w = [int]$size[0]; $hh = [int]$size[1]
  Write-Host "[$label] window client: ${w}x${hh}"

  $p1 = Save-WindowShot $h "${label}_1_shelf.png"

  $open = Find-Gold $p1 'open'
  [WinApi]::Click($h, $open.x, $open.y)
  Start-Sleep -Seconds 4
  $p2 = Save-WindowShot $h "${label}_2_chapters.png"

  $badge = Find-Gold $p2 'badge'
  [WinApi]::Click($h, $badge.x, $badge.y)
  Start-Sleep -Seconds 3
  Save-WindowShot $h "${label}_3_stage.png" | Out-Null

  # the three HUD buttons are a centred row: ضربة / مهارة / استدعاء
  $by = $hh - 56
  [WinApi]::Click($h, [int]($w / 2) - 88, $by)
  Start-Sleep -Milliseconds 800
  [WinApi]::Click($h, [int]($w / 2), $by)
  Start-Sleep -Milliseconds 800
  [WinApi]::Click($h, [int]($w / 2) + 88, $by)
  Start-Sleep -Seconds 2
  Save-WindowShot $h "${label}_4_fight.png" | Out-Null

  1..4 | ForEach-Object { [WinApi]::Key(0x20); Start-Sleep -Milliseconds 350 }
  [WinApi]::Key(0x45)
  Start-Sleep -Seconds 2
  Save-WindowShot $h "${label}_5_fight_later.png" | Out-Null

  Stop-App
}

# 1) default: the app sizes itself to this screen
$env:RAWIVALLEY_WINDOW = ''
$screen = Desktop
Write-Host "desktop: $($screen.Width)x$($screen.Height)"
Run-Flow 'win_autofit'

# 2) a deliberately small window, to prove nothing is clipped or overflows
$env:RAWIVALLEY_WINDOW = '800x450'
Run-Flow 'win_small'

Write-Host 'smoke test done'
