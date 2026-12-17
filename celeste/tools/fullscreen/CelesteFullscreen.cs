using System;
using System.Runtime.InteropServices;
using System.Threading;
using System.Diagnostics;

internal static class CelesteFullscreen
{
    [StructLayout(LayoutKind.Sequential)]
    private struct RECT
    {
        public int Left, Top, Right, Bottom;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct MONITORINFO
    {
        public int cbSize;
        public RECT rcMonitor;
        public RECT rcWork;
        public int dwFlags;
    }

    [DllImport("user32.dll")]
    private static extern IntPtr GetForegroundWindow();

    [DllImport("user32.dll")]
    private static extern IntPtr GetDesktopWindow();

    [DllImport("user32.dll")]
    private static extern IntPtr GetShellWindow();

    [DllImport("user32.dll")]
    private static extern bool IsIconic(IntPtr hwnd);

    [DllImport("user32.dll")]
    private static extern bool IsWindow(IntPtr hwnd);

    [DllImport("user32.dll")]
    private static extern bool IsWindowVisible(IntPtr hwnd);

    [DllImport("user32.dll")]
    private static extern IntPtr MonitorFromWindow(
        IntPtr hwnd, uint flags);

    [DllImport("user32.dll")]
    private static extern bool GetMonitorInfo(
        IntPtr monitor, ref MONITORINFO info);

    [DllImport("user32.dll")]
    private static extern IntPtr SetThreadDpiAwarenessContext(
        IntPtr context);

    [DllImport("dwmapi.dll")]
    private static extern int DwmGetWindowAttribute(
        IntPtr hwnd, int attribute,
        out RECT rect, int size);

    [DllImport("user32.dll")]
    private static extern uint GetWindowThreadProcessId(
        IntPtr hwnd, out uint processId);

    private const int PollIntervalMs = 150;
    private const int CacheLifetimeMs = 5000;

    private static readonly Stopwatch Clock =
        Stopwatch.StartNew();

    private static uint cachedProcessId = 0;
    private static bool cachedIsWaku = false;
    private static long cacheTimestamp = -CacheLifetimeMs;

    private static IntPtr lastExternalWindow = IntPtr.Zero;
    private static uint lastExternalProcessId = 0;

    private static bool IsWakuProcess(uint processId)
    {
        if (processId == 0)
            return false;

        long now = Clock.ElapsedMilliseconds;

        if (processId == cachedProcessId &&
            now - cacheTimestamp < CacheLifetimeMs)
        {
            return cachedIsWaku;
        }

        bool isWaku;

        try
        {
            using (Process process =
                Process.GetProcessById((int)processId))
            {
                isWaku = string.Equals(
                    process.ProcessName,
                    "waku",
                    StringComparison.OrdinalIgnoreCase);
            }
        }
        catch
        {
            cachedProcessId = 0;
            return false;
        }

        cachedProcessId = processId;
        cachedIsWaku = isWaku;
        cacheTimestamp = now;

        return isWaku;
    }

    private static void ClearExternalWindow()
    {
        lastExternalWindow = IntPtr.Zero;
        lastExternalProcessId = 0;
    }

    private static bool IsUsableWindow(IntPtr hwnd)
    {
        return
            hwnd != IntPtr.Zero &&
            hwnd != GetDesktopWindow() &&
            hwnd != GetShellWindow() &&
            IsWindow(hwnd) &&
            IsWindowVisible(hwnd) &&
            !IsIconic(hwnd);
    }

    private static bool CoversMonitor(IntPtr hwnd)
    {
        if (!IsUsableWindow(hwnd))
            return false;

        IntPtr monitor = MonitorFromWindow(hwnd, 2);

        MONITORINFO info = new MONITORINFO();
        info.cbSize = Marshal.SizeOf(typeof(MONITORINFO));

        if (!GetMonitorInfo(monitor, ref info))
            return false;

        RECT rect;

        int result = DwmGetWindowAttribute(
            hwnd, 9, out rect,
            Marshal.SizeOf(typeof(RECT)));

        if (result != 0)
            return false;

        const int tolerance = 2;

        return
            Math.Abs(rect.Left - info.rcMonitor.Left)
                <= tolerance &&
            Math.Abs(rect.Top - info.rcMonitor.Top)
                <= tolerance &&
            Math.Abs(rect.Right - info.rcMonitor.Right)
                <= tolerance &&
            Math.Abs(rect.Bottom - info.rcMonitor.Bottom)
                <= tolerance;
    }

    private static bool DetectFullscreen()
    {
        IntPtr hwnd = GetForegroundWindow();

        if (!IsUsableWindow(hwnd))
        {
            ClearExternalWindow();
            return false;
        }

        uint processId;
        GetWindowThreadProcessId(hwnd, out processId);

        if (processId == 0)
        {
            ClearExternalWindow();
            return false;
        }

        if (IsWakuProcess(processId))
        {
            if (!IsUsableWindow(lastExternalWindow))
            {
                ClearExternalWindow();
                return false;
            }

            uint externalProcessId;

            GetWindowThreadProcessId(
                lastExternalWindow,
                out externalProcessId);

            if (externalProcessId == 0 ||
                externalProcessId != lastExternalProcessId)
            {
                ClearExternalWindow();
                return false;
            }

            return CoversMonitor(lastExternalWindow);
        }

        lastExternalWindow = hwnd;
        lastExternalProcessId = processId;

        return CoversMonitor(hwnd);
    }

    private static void Main(string[] args)
    {
        SetThreadDpiAwarenessContext(new IntPtr(-4));

        bool? previous = null;

        while (true)
        {
            bool fullscreen = DetectFullscreen();

            if (!previous.HasValue ||
                previous.Value != fullscreen)
            {
                Console.WriteLine(
                    fullscreen ? "FULLSCREEN" : "NORMAL");

                Console.Out.Flush();

                previous = fullscreen;
            }

            Thread.Sleep(PollIntervalMs);
        }
    }
}