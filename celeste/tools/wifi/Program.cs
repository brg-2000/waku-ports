using System;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using Windows.Devices.Radios;

internal static class Program
{
    private static readonly TimeSpan Timeout =
        TimeSpan.FromSeconds(10);

    private static int Fail(int code, string message)
    {
        Console.Error.WriteLine("ERROR " + message);
        return code;
    }

    private static int Success(RadioState state)
    {
        Console.WriteLine(
            "OK " + state.ToString().ToUpperInvariant()
        );

        return 0;
    }

    [STAThread]
    private static int Main(string[] args)
    {
        if (args.Length != 1)
            return Fail(1, "Usage: status | on | off | toggle");

        string command = args[0].ToLowerInvariant();

        if (command is not ("status" or "on" or "off" or "toggle"))
            return Fail(1, "Unknown command");

        try
        {
            using var mutex = new Mutex(
                false,
                @"Local\CelesteWifiControl"
            );

            bool acquired = false;

            try
            {
                try
                {
                    acquired = mutex.WaitOne(0);
                }
                catch (AbandonedMutexException)
                {
                    acquired = true;
                }

                if (!acquired)
                    return Fail(2, "Another command is running");

                return Execute(command);
            }
            finally
            {
                if (acquired)
                    mutex.ReleaseMutex();
            }
        }
        catch (TimeoutException)
        {
            return Fail(9, "Windows API timeout");
        }
        catch (Exception ex)
        {
            return Fail(9, ex.GetBaseException().Message);
        }
    }

    private static T Wait<T>(Task<T> task)
    {
        return task.WaitAsync(Timeout)
            .GetAwaiter()
            .GetResult();
    }

    private static int Execute(string command)
    {
        if (command != "status")
        {
            var access = Wait(
                Radio.RequestAccessAsync().AsTask()
            );

            if (access != RadioAccessStatus.Allowed)
                return Fail(3, "Access denied: " + access);
        }

        var radios = Wait(
            Radio.GetRadiosAsync().AsTask()
        );

        var wifi = radios
            .Where(r => r.Kind == RadioKind.WiFi)
            .ToArray();

        if (wifi.Length == 0)
            return Fail(4, "No Wi-Fi radio found");

        if (wifi.Length != 1)
            return Fail(5, "Multiple Wi-Fi radios found");

        Radio radio = wifi[0];
        RadioState initial = radio.State;

        if (command == "status")
            return Success(initial);

        if (initial != RadioState.On &&
            initial != RadioState.Off)
        {
            return Fail(
                6,
                "Radio unavailable: " + initial
            );
        }

        RadioState target = command switch
        {
            "on" => RadioState.On,
            "off" => RadioState.Off,
            _ => initial == RadioState.On
                ? RadioState.Off
                : RadioState.On
        };

        if (initial == target)
            return Success(target);

        var result = Wait(
            radio.SetStateAsync(target).AsTask()
        );

        if (result != RadioAccessStatus.Allowed)
            return Fail(7, "State change refused: " + result);

        for (int i = 0; i < 50; i++)
        {
            if (radio.State == target)
                return Success(target);

            Thread.Sleep(100);
        }

        return Fail(
            8,
            "State not confirmed: " + radio.State
        );
    }
}