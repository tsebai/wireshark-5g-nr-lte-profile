$ErrorActionPreference = "Stop"

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WsDesktopCap {
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr hWnd, int X, int Y, int nWidth, int nHeight, bool bRepaint);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);
    [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr hWnd, IntPtr hdc, uint flags);
    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
    [DllImport("user32.dll")] public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint processId);
    [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
    [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint from, uint to, bool attach);
    [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] public static extern void mouse_event(uint flags, uint dx, uint dy, uint data, UIntPtr extra);
    [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr hWnd, int attr, out RECT rect, int size);
}
"@

[WsDesktopCap]::SetProcessDPIAware() | Out-Null
[WsDesktopCap]::SetThreadDpiAwarenessContext([IntPtr](-4)) | Out-Null

$RepoRoot = Split-Path -Parent $PSScriptRoot
$WsExe = "C:\Program Files\Wireshark\Wireshark.exe"
if (-not (Test-Path $WsExe)) {
    throw "Wireshark.exe not found at $WsExe"
}

# Ensure profile is up to date in %APPDATA%\Wireshark\profiles\5G-NR-LTE-Field
powershell -ExecutionPolicy Bypass -File (Join-Path $RepoRoot "install.ps1")

$OutDir = Join-Path $RepoRoot "screenshots"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

function Capture-WiresharkTrace {
    param(
        [string]$TraceRelPath,
        [int]$PacketNumber,
        [string]$OutFileName
    )

    $TraceFull = Join-Path $RepoRoot $TraceRelPath
    $OutFull = Join-Path $OutDir $OutFileName

    $proc = Start-Process -FilePath $WsExe -ArgumentList @("-C", "5G-NR-LTE-Field", "-o", "gui.layout_content_3:NONE", "-g", "$PacketNumber", "-r", $TraceFull) -PassThru

    $hwnd = [IntPtr]::Zero
    for ($i = 0; $i -lt 40; $i++) {
        Start-Sleep -Milliseconds 500
        $proc.Refresh()
        if ($proc.MainWindowHandle -ne [IntPtr]::Zero -and $proc.MainWindowTitle -like "*$([IO.Path]::GetFileName($TraceFull))*") {
            $hwnd = $proc.MainWindowHandle
            break
        }
    }
    if ($hwnd -eq [IntPtr]::Zero) {
        Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
        throw "Wireshark main window handle did not appear"
    }

    Start-Sleep -Seconds 3
    [WsDesktopCap]::ShowWindow($hwnd, 9) | Out-Null
    Start-Sleep -Milliseconds 300
    $area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    # Leave room at the right edge for desktop recording controls, outside our window.
    [WsDesktopCap]::MoveWindow($hwnd, $area.X, $area.Y, $area.Width - 100, $area.Height, $true) | Out-Null
    $shell = New-Object -ComObject WScript.Shell
    $shell.AppActivate($proc.Id) | Out-Null
    [uint32]$foregroundPid = 0
    $foregroundThread = [WsDesktopCap]::GetWindowThreadProcessId([WsDesktopCap]::GetForegroundWindow(), [ref]$foregroundPid)
    $ownThread = [WsDesktopCap]::GetCurrentThreadId()
    $attached = [WsDesktopCap]::AttachThreadInput($ownThread, $foregroundThread, $true)
    try {
        [WsDesktopCap]::BringWindowToTop($hwnd) | Out-Null
        [WsDesktopCap]::SetForegroundWindow($hwnd) | Out-Null
    } finally {
        if ($attached) { [WsDesktopCap]::AttachThreadInput($ownThread, $foregroundThread, $false) | Out-Null }
    }
    Start-Sleep -Seconds 1
    if ([WsDesktopCap]::GetForegroundWindow() -ne $hwnd) {
        throw "Wireshark did not become the foreground window; refusing to capture another application."
    }

    # Read the real Qt widgets through Windows accessibility, avoiding guessed tab order.
    $root = [System.Windows.Automation.AutomationElement]::FromHandle($hwnd)
    $treeCondition = New-Object System.Windows.Automation.PropertyCondition(
        [System.Windows.Automation.AutomationElement]::ControlTypeProperty,
        [System.Windows.Automation.ControlType]::Tree)
    $trees = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, $treeCondition)
    $packetList = $trees | Where-Object { $_.Current.Name -eq 'Packet list' } | Select-Object -First 1
    $details = $trees | Where-Object { $_.Current.Name -ne 'Packet list' } | Select-Object -First 1
    if (-not $packetList -or -not $details) { throw 'Wireshark packet widgets were not found.' }
    $listBounds = $packetList.Current.BoundingRectangle
    $detailsBounds = $details.Current.BoundingRectangle
    # Give the decoded ASN.1 tree most of the window, preserving the packet list.
    $splitX = [int]($listBounds.Left + 500)
    $splitY = [int](($listBounds.Bottom + $detailsBounds.Top) / 2)
    [WsDesktopCap]::SetCursorPos($splitX, $splitY) | Out-Null
    [WsDesktopCap]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 150
    [WsDesktopCap]::SetCursorPos($splitX, [int]($listBounds.Top + 200)) | Out-Null
    Start-Sleep -Milliseconds 200
    [WsDesktopCap]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
    # Keep the frame selected by -g visible after resizing, without opening a dialog.
    [WsDesktopCap]::SetCursorPos([int]$listBounds.Left + 180, [int]$listBounds.Top + 60) | Out-Null
    [WsDesktopCap]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero)
    [WsDesktopCap]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
    # Return to the exact requested frame with the built-in Go to Packet control.
    [System.Windows.Forms.SendKeys]::SendWait("^g")
    Start-Sleep -Milliseconds 250
    [System.Windows.Forms.SendKeys]::SendWait("$PacketNumber{ENTER}{ESC}")
    Start-Sleep -Milliseconds 500
    [WsDesktopCap]::SetCursorPos([int]$listBounds.Left + 180, [int]$listBounds.Top + 270) | Out-Null
    [WsDesktopCap]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero)
    [WsDesktopCap]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
    [System.Windows.Forms.SendKeys]::SendWait("{HOME}{DOWN}{DOWN}+{RIGHT}")
    Start-Sleep -Milliseconds 300

    # These row offsets were checked against tshark -V for the supplied frames.
    if ($PacketNumber -eq 51) {
        [System.Windows.Forms.SendKeys]::SendWait("{HOME}{DOWN 13}+{LEFT}{DOWN 5}")
    } else {
        [System.Windows.Forms.SendKeys]::SendWait("{HOME}{DOWN 130}+{LEFT}{HOME}{DOWN 104}+{LEFT}{HOME}{DOWN 77}+{LEFT}{HOME}{DOWN 84}")
    }
    [WsDesktopCap]::SetCursorPos($area.Right - 50, $area.Top + 20) | Out-Null
    Start-Sleep -Seconds 1

    $rect = New-Object WsDesktopCap+RECT
    if ([WsDesktopCap]::GetForegroundWindow() -ne $hwnd) {
        throw "Wireshark lost foreground focus; refusing to capture another application."
    }
    if ([WsDesktopCap]::DwmGetWindowAttribute($hwnd, 9, [ref]$rect, 16) -ne 0) {
        throw "Unable to read the exact visible Wireshark window bounds."
    }

    # DWM supplies the visible window rectangle without invisible resize borders.
    $x = $rect.Left
    $y = $rect.Top
    $w = $rect.Right - $rect.Left
    $h = $rect.Bottom - $rect.Top
    if ($x -lt $area.Left -or $y -lt $area.Top -or $rect.Right -gt $area.Right -or $rect.Bottom -gt $area.Bottom) {
        throw "Wireshark window exceeds the desktop working area."
    }

    # Capture the actual window pixels through Windows, excluding overlapping
    # desktop notifications. Crop only invisible borders using the DWM rectangle.
    $outer = New-Object WsDesktopCap+RECT
    [WsDesktopCap]::GetWindowRect($hwnd, [ref]$outer) | Out-Null
    $windowBitmap = New-Object System.Drawing.Bitmap(($outer.Right - $outer.Left), ($outer.Bottom - $outer.Top))
    $gfx = [System.Drawing.Graphics]::FromImage($windowBitmap)
    $hdc = $gfx.GetHdc()
    try {
        if (-not [WsDesktopCap]::PrintWindow($hwnd, $hdc, 2)) { throw 'Native Wireshark window capture failed.' }
    } finally {
        $gfx.ReleaseHdc($hdc)
        $gfx.Dispose()
    }
    $crop = New-Object System.Drawing.Rectangle(($x - $outer.Left), ($y - $outer.Top), $w, $h)
    $bmp = $windowBitmap.Clone($crop, $windowBitmap.PixelFormat)
    try { $bmp.Save($OutFull, [System.Drawing.Imaging.ImageFormat]::Png) }
    finally { $bmp.Dispose(); $windowBitmap.Dispose() }

    Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue

    $len = (Get-Item $OutFull).Length
    if ($len -lt 35000) {
        throw "Captured image $OutFull is unexpectedly small ($len bytes) - ensure script runs in an interactive Windows desktop session (not a headless sandbox)."
    }
    Write-Host "[OK] Captured real Wireshark 4.x screenshot: $OutFull (${w}x${h}, $len bytes)" -ForegroundColor Green
}

Capture-WiresharkTrace -TraceRelPath "traces\01_5g_nr_sa_registration_rrc_nas5gs_uecap.pcapng" -PacketNumber 51 -OutFileName "01-wireshark-5g-sa-registration-profile.png"
Capture-WiresharkTrace -TraceRelPath "traces\02_5g_nsa_endc_scg_addition_lte_nr_rrc.pcapng" -PacketNumber 8 -OutFileName "02-wireshark-5g-nsa-endc-reconfig-profile.png"
