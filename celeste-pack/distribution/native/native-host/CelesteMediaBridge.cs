using System;
using System.IO;
using System.Text;
using System.Collections.Generic;
using System.Web.Script.Serialization;
using System.Globalization;

internal static class CelesteMediaBridge
{
    private static readonly UTF8Encoding Utf8 =
        new UTF8Encoding(false, true);

    private static readonly JavaScriptSerializer Json =
        new JavaScriptSerializer {
            MaxJsonLength = 16384,
            RecursionLimit = 12
        };

    private static bool ReadExact(Stream stream, byte[] buffer)
    {
        int offset = 0;

        while (offset < buffer.Length)
        {
            int count = stream.Read(
                buffer, offset, buffer.Length - offset);

            if (count == 0)
                return false;

            offset += count;
        }

        return true;
    }

    private static void Reply(Stream output, object response)
    {
        byte[] data = Utf8.GetBytes(Json.Serialize(response));
        byte[] size = BitConverter.GetBytes(data.Length);

        output.Write(size, 0, size.Length);
        output.Write(data, 0, data.Length);
        output.Flush();
    }

    private static string Field(
        Dictionary<string, object> obj,
        string name,
        int maxLength)
    {
        object value;

        if (!obj.TryGetValue(name, out value))
            return "";

        string text = value as string;

        if (text == null || text.Length > maxLength)
            throw new InvalidDataException("Invalid field: " + name);

        return text.Trim();
    }

    private static object SaveMetadata(
        Dictionary<string, object> message)
    {
        object rawTracks;

        if (!message.TryGetValue("tracks", out rawTracks))
            throw new InvalidDataException("Missing tracks");

        object[] tracks = rawTracks as object[];

        if (tracks == null || tracks.Length > 20)
            throw new InvalidDataException("Invalid tracks");

        var clean = new List<object>();

        foreach (object raw in tracks)
        {
            var track = raw as Dictionary<string, object>;

            if (track == null)
                throw new InvalidDataException("Invalid track");

            string title = Field(track, "title", 512);
            string artist = Field(track, "artist", 512);
            string album = Field(track, "album", 512);

            if (title.Length == 0 || artist.Length == 0)
                continue;

            clean.Add(new {
                title = title,
                artist = artist,
                album = album
            });
        }

        string directory = Path.Combine(
            Environment.GetFolderPath(
                Environment.SpecialFolder.LocalApplicationData),
            "CelesteMediaBridge");

        Directory.CreateDirectory(directory);

        string path = Path.Combine(directory, "metadata.json");

        string temporary = Path.Combine(
            directory,
            "metadata-" + Guid.NewGuid().ToString("N") + ".tmp");

        var payload = new {
            schemaVersion = 1,
            source = "deezer",
            tracks = clean,
            updatedAt = DateTime.UtcNow.ToString(
                "o", CultureInfo.InvariantCulture)
        };

        try
        {
            File.WriteAllText(
                temporary, Json.Serialize(payload), Utf8);

            if (File.Exists(path))
                File.Replace(temporary, path, null);
            else
                File.Move(temporary, path);
        }
        finally
        {
            if (File.Exists(temporary))
                File.Delete(temporary);
        }

        return new {
            ok = true,
            version = "0.2.0",
            savedTracks = clean.Count
        };
    }

    private static int Main()
    {
        Stream input = Console.OpenStandardInput();
        Stream output = Console.OpenStandardOutput();

        try
        {
            byte[] header = new byte[4];

            if (!ReadExact(input, header))
                return 1;

            int length = BitConverter.ToInt32(header, 0);

            if (length <= 0 || length > 16384)
                return 2;

            byte[] data = new byte[length];

            if (!ReadExact(input, data))
                return 3;

            var message = Json.DeserializeObject(
                Utf8.GetString(data))
                as Dictionary<string, object>;

            if (message == null)
                throw new InvalidDataException("Invalid message");

            string type = Field(message, "type", 32);

            if (type == "ping")
            {
                Reply(output, new {
                    ok = true,
                    bridge = "Celeste Media Bridge",
                    version = "0.2.0",
                    receivedBytes = length
                });
            }
            else if (type == "metadata")
            {
                Reply(output, SaveMetadata(message));
            }
            else
            {
                Reply(output, new {
                    ok = false,
                    error = "Unsupported message"
                });
            }

            return 0;
        }
        catch (Exception)
        {
            try
            {
                Reply(output, new {
                    ok = false,
                    error = "Invalid message or storage failure"
                });
            }
            catch { }

            return 4;
        }
    }
}