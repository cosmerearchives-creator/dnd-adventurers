# Runs a game test on a separate, never-shown Windows desktop, so no window can appear on screen.
param([Parameter(Mandatory)][string]$Test, [string]$Size = "1280x720", [int]$TimeoutSec = 100)

Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class HiddenDesk {
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
  public struct STARTUPINFO {
    public int cb; public string lpReserved; public string lpDesktop; public string lpTitle;
    public int dwX, dwY, dwXSize, dwYSize, dwXCountChars, dwYCountChars, dwFillAttribute, dwFlags;
    public short wShowWindow, cbReserved2; public IntPtr lpReserved2, hStdInput, hStdOutput, hStdError;
  }
  [StructLayout(LayoutKind.Sequential)]
  public struct PROCESS_INFORMATION { public IntPtr hProcess, hThread; public int dwProcessId, dwThreadId; }
  [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
  public static extern IntPtr CreateDesktop(string name, IntPtr device, IntPtr devmode, int flags, uint access, IntPtr attrs);
  [DllImport("user32.dll")] public static extern bool CloseDesktop(IntPtr desk);
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
  public static extern bool CreateProcess(string app, string cmd, IntPtr pa, IntPtr ta, bool inherit, uint flags,
    IntPtr env, string dir, ref STARTUPINFO si, out PROCESS_INFORMATION pi);
  [DllImport("kernel32.dll")] public static extern uint WaitForSingleObject(IntPtr h, uint ms);
  [DllImport("kernel32.dll")] public static extern bool TerminateProcess(IntPtr h, uint code);
  [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
}
"@

$godot = "D:\The Amnesia Dimension\Local Toolchain\Godot451\Godot_v4.5.1-stable_win64.exe"
$log = Join-Path $env:TEMP "cinder_hidden.log"
$project = Join-Path (Split-Path $PSScriptRoot -Parent) "game"
Remove-Item -LiteralPath $log -ErrorAction SilentlyContinue
$desk = [HiddenDesk]::CreateDesktop("cc_test", [IntPtr]::Zero, [IntPtr]::Zero, 0, 0x10000000, [IntPtr]::Zero)
if ($desk -eq [IntPtr]::Zero) { "could not make the hidden desktop"; exit 1 }
$si = New-Object HiddenDesk+STARTUPINFO
$si.cb = [Runtime.InteropServices.Marshal]::SizeOf($si)
$si.lpDesktop = "cc_test"
$pi = New-Object HiddenDesk+PROCESS_INFORMATION
$cmd = "`"$godot`" --path `"$project`" --log-file `"$log`" --resolution $Size --disable-vsync --audio-driver Dummy -- --$Test"
if ([HiddenDesk]::CreateProcess([NullString]::Value, $cmd, [IntPtr]::Zero, [IntPtr]::Zero, $false, 0, [IntPtr]::Zero, [NullString]::Value, [ref]$si, [ref]$pi)) {
  if ([HiddenDesk]::WaitForSingleObject($pi.hProcess, $TimeoutSec * 1000) -ne 0) {
    [void][HiddenDesk]::TerminateProcess($pi.hProcess, 1)
    "timed out"
  }
  [void][HiddenDesk]::CloseHandle($pi.hThread); [void][HiddenDesk]::CloseHandle($pi.hProcess)
} else { "could not start the game" }
[void][HiddenDesk]::CloseDesktop($desk)
if (Test-Path $log) { Select-String -LiteralPath $log -Pattern "SHOT|PERF|PADTEST|SCRIPT ERROR|   at:" | ForEach-Object { $_.Line } }
