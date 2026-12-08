$ErrorActionPreference = "Stop"

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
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
    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
}
"@

[WsDesktopCap]::SetProcessDPIAware() | Out-Null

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

    Stop-Process -Name "Wireshark" -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 500

    $proc = Start-Process -FilePath $WsExe -ArgumentList @("-C", "5G-NR-LTE-Field", "-g", "$PacketNumber", "-r", $TraceFull) -PassThru

    $hwnd = [IntPtr]::Zero
    for ($i = 0; $i -lt 40; $i++) {
        Start-Sleep -Milliseconds 500
        $proc.Refresh()
        if ($proc.MainWindowHandle -ne [IntPtr]::Zero) {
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
    [WsDesktopCap]::MoveWindow($hwnd, 50, 40, 1560, 940, $true) | Out-Null
    [WsDesktopCap]::SetForegroundWindow($hwnd) | Out-Null
    Start-Sleep -Seconds 1

    # Move keyboard focus into Packet Details tree and expand 3GPP RRC/NAS subtree
    [System.Windows.Forms.SendKeys]::SendWait("{TAB}")
    Start-Sleep -Milliseconds 300
    [System.Windows.Forms.SendKeys]::SendWait("{DOWN}{DOWN}{DOWN}")
    Start-Sleep -Milliseconds 250
    [System.Windows.Forms.SendKeys]::SendWait("+{RIGHT}")
    Start-Sleep -Milliseconds 400
    [System.Windows.Forms.SendKeys]::SendWait("{DOWN}")
    Start-Sleep -Milliseconds 250
    [System.Windows.Forms.SendKeys]::SendWait("+{RIGHT}")
    Start-Sleep -Seconds 1

    $rect = New-Object WsDesktopCap+RECT
    [WsDesktopCap]::GetWindowRect($hwnd, [ref]$rect) | Out-Null

    # Trim Windows 10/11 7px invisible DWM shadow border so ONLY the Wireshark window is captured
    $x = $rect.Left + 7
    $y = $rect.Top
    $w = ($rect.Right - $rect.Left) - 14
    $h = ($rect.Bottom - $rect.Top) - 7

    $bmp = New-Object System.Drawing.Bitmap($w, $h)
    $gfx = [System.Drawing.Graphics]::FromImage($bmp)
    $gfx.CopyFromScreen($x, $y, 0, 0, (New-Object System.Drawing.Size($w, $h)))
    $bmp.Save($OutFull, [System.Drawing.Imaging.ImageFormat]::Png)
    $gfx.Dispose()
    $bmp.Dispose()

    Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue

    $len = (Get-Item $OutFull).Length
    if ($len -lt 35000) {
        throw "Captured image $OutFull is unexpectedly small ($len bytes) - ensure script runs in an interactive Windows desktop session (not a headless sandbox)."
    }
    Write-Host "[OK] Captured real Wireshark 4.x screenshot: $OutFull (${w}x${h}, $len bytes)" -ForegroundColor Green
}

Capture-WiresharkTrace -TraceRelPath "traces\01_5g_nr_sa_registration_rrc_nas5gs_uecap.pcapng" -PacketNumber 51 -OutFileName "01-wireshark-5g-sa-registration-profile.png"
Capture-WiresharkTrace -TraceRelPath "traces\02_5g_nsa_endc_scg_addition_lte_nr_rrc.pcapng" -PacketNumber 8 -OutFileName "02-wireshark-5g-nsa-endc-reconfig-profile.png"
