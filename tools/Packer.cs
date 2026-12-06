using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Security.Cryptography;
using System.Text;
using System.Threading;
using System.Windows.Forms;

// Single-file robotbotweb launcher.
//
// The browser payload is embedded as a ZIP resource. On first start it is
// extracted to %LOCALAPPDATA%\robotbotweb\app\<payload-hash>\ so the executable
// can live anywhere (Downloads, USB key, Program Files) without writing next to
// itself. The profile is kept separately in %LOCALAPPDATA%\robotbotweb\profile
// so upgrades never overwrite bookmarks, history or settings.
internal static class Program
{
    private const string PayloadResource = "robotbotweb.payload";
    private const string MetaResource = "robotbotweb.meta";

    [STAThread]
    private static int Main(string[] args)
    {
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);

        try
        {
            Assembly assembly = Assembly.GetExecutingAssembly();
            string hash = GetPayloadHash(assembly);
            string root = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "robotbotweb");
            string appRoot = Path.Combine(root, "app");
            string appDir = Path.Combine(appRoot, hash.Substring(0, 16));

            EnsurePayload(assembly, hash, appDir);
            TryCleanupOldApps(appRoot, appDir);

            string firefox = Path.Combine(Path.Combine(appDir, "firefox"), "firefox.exe");
            if (!File.Exists(firefox))
            {
                throw new FileNotFoundException(
                    "Le moteur Firefox est introuvable apres extraction.", firefox);
            }

            string profile = Path.Combine(root, "profile");
            Directory.CreateDirectory(profile);

            // Re-apply the packaged preference template on every start. This is
            // how robotbotweb keeps its hardening even after a browser update.
            string template = Path.Combine(Path.Combine(appDir, "profile"), "user.js");
            string userJs = Path.Combine(profile, "user.js");
            if (File.Exists(template))
            {
                try
                {
                    File.Copy(template, userJs, true);
                }
                catch (IOException)
                {
                    // The browser can still start with the previous user.js.
                }
                catch (UnauthorizedAccessException)
                {
                }
            }

            Environment.SetEnvironmentVariable("MOZ_CRASHREPORTER_DISABLE", "1");
            Environment.SetEnvironmentVariable("MOZ_CRASHREPORTER", "0");
            Environment.SetEnvironmentVariable("MOZ_CRASHREPORTER_NO_REPORT", "1");

            StringBuilder command = new StringBuilder();
            command.Append("-profile \"").Append(profile).Append('"');
            for (int i = 0; i < args.Length; i++)
            {
                command.Append(" \"").Append(args[i].Replace("\"", "\\\"")).Append('"');
            }

            ProcessStartInfo info = new ProcessStartInfo();
            info.FileName = firefox;
            info.Arguments = command.ToString();
            info.WorkingDirectory = appDir;
            info.UseShellExecute = false;
            Process.Start(info);
            return 0;
        }
        catch (Exception ex)
        {
            MessageBox.Show(
                "Impossible de demarrer robotbotweb.\n\n" + ex.Message,
                "robotbotweb",
                MessageBoxButtons.OK,
                MessageBoxIcon.Error);
            return 1;
        }
    }

    // Remove payload directories left behind by older robotbotweb versions so
    // upgrades do not accumulate hundreds of megabytes. Best effort only: skip
    // everything while a Firefox process is running, and ignore locked files.
    private static void TryCleanupOldApps(string appRoot, string currentAppDir)
    {
        try
        {
            if (Process.GetProcessesByName("firefox").Length > 0)
            {
                return;
            }
            if (!Directory.Exists(appRoot))
            {
                return;
            }

            string current = Path.GetFullPath(currentAppDir).TrimEnd(
                Path.DirectorySeparatorChar);
            foreach (string dir in Directory.GetDirectories(appRoot))
            {
                if (string.Equals(
                    Path.GetFullPath(dir).TrimEnd(Path.DirectorySeparatorChar),
                    current,
                    StringComparison.OrdinalIgnoreCase))
                {
                    continue;
                }
                if (!File.Exists(Path.Combine(dir, ".complete")))
                {
                    continue;
                }
                try
                {
                    Directory.Delete(dir, true);
                }
                catch
                {
                    // A file is still in use; leave this directory for next time.
                }
            }
        }
        catch
        {
        }
    }

    private static void EnsurePayload(Assembly assembly, string hash, string appDir)
    {
        string marker = Path.Combine(appDir, ".complete");
        if (File.Exists(marker))
        {
            return;
        }

        string parent = Path.GetDirectoryName(appDir);
        Directory.CreateDirectory(parent);

        // Serialize extraction when the user double-clicks several times.
        using (Mutex mutex = new Mutex(false, "Local\\robotbotweb-extract"))
        {
            bool locked = false;
            try
            {
                try
                {
                    locked = mutex.WaitOne(TimeSpan.FromMinutes(10));
                }
                catch (AbandonedMutexException)
                {
                    locked = true;
                }

                if (File.Exists(marker))
                {
                    return;
                }

                if (!locked)
                {
                    throw new TimeoutException(
                        "Une autre instance de robotbotweb prepare le navigateur. Reessaie dans un instant.");
                }

                using (SplashForm splash = new SplashForm(
                    "Premiere execution : extraction du navigateur..."))
                {
                    Exception failure = null;
                    Thread worker = new Thread(delegate()
                    {
                        try
                        {
                            Extract(assembly, hash, appDir, delegate(int percent, string message)
                            {
                                TryPost(splash, delegate
                                {
                                    splash.SetProgress(percent, message);
                                });
                            });
                        }
                        catch (Exception ex)
                        {
                            failure = ex;
                        }
                        finally
                        {
                            TryPost(splash, delegate
                            {
                                splash.Close();
                            });
                        }
                    });
                    worker.IsBackground = true;

                    // Start extraction once the message loop is running, so the
                    // splash can always receive its progress and close messages.
                    splash.Shown += delegate
                    {
                        try
                        {
                            worker.Start();
                        }
                        catch (Exception ex)
                        {
                            failure = ex;
                            splash.Close();
                        }
                    };

                    Application.Run(splash);
                    worker.Join();

                    if (failure != null)
                    {
                        throw new InvalidOperationException(
                            "Extraction du paquet impossible.", failure);
                    }
                }
            }
            finally
            {
                if (locked)
                {
                    mutex.ReleaseMutex();
                }
            }
        }
    }

    private static void TryPost(Form form, MethodInvoker action)
    {
        try
        {
            if (form.IsDisposed || !form.IsHandleCreated)
            {
                return;
            }
            form.BeginInvoke(action);
        }
        catch (ObjectDisposedException)
        {
        }
        catch (InvalidOperationException)
        {
        }
    }

    private static void Extract(
        Assembly assembly,
        string hash,
        string appDir,
        Action<int, string> progress)
    {
        string parent = Path.GetDirectoryName(appDir);
        string temp = appDir + ".tmp-" + Guid.NewGuid().ToString("N");
        if (Directory.Exists(temp))
        {
            Directory.Delete(temp, true);
        }

        // Remove leftovers from an interrupted first run.
        try
        {
            foreach (string stale in Directory.GetDirectories(
                parent, Path.GetFileName(appDir) + ".tmp-*"))
            {
                try
                {
                    Directory.Delete(stale, true);
                }
                catch
                {
                }
            }
        }
        catch
        {
        }

        Directory.CreateDirectory(temp);

        try
        {
            using (Stream stream = assembly.GetManifestResourceStream(PayloadResource))
            {
                if (stream == null)
                {
                    throw new InvalidOperationException("Paquet embarque introuvable.");
                }

                using (ZipArchive zip = new ZipArchive(stream, ZipArchiveMode.Read))
                {
                    int total = zip.Entries.Count;
                    int done = 0;
                    string prefix = Path.GetFullPath(temp) + Path.DirectorySeparatorChar;

                    foreach (ZipArchiveEntry entry in zip.Entries)
                    {
                        string relative = entry.FullName.Replace('/', Path.DirectorySeparatorChar);
                        if (relative.Length == 0 ||
                            relative.EndsWith(Path.DirectorySeparatorChar.ToString(), StringComparison.Ordinal))
                        {
                            done++;
                            continue;
                        }

                        string destination = Path.GetFullPath(Path.Combine(temp, relative));
                        if (!destination.StartsWith(prefix, StringComparison.OrdinalIgnoreCase))
                        {
                            throw new IOException("Entree de paquet invalide : " + entry.FullName);
                        }

                        string directory = Path.GetDirectoryName(destination);
                        if (!Directory.Exists(directory))
                        {
                            Directory.CreateDirectory(directory);
                        }

                        if (entry.Length == 0)
                        {
                            File.WriteAllBytes(destination, new byte[0]);
                        }
                        else
                        {
                            entry.ExtractToFile(destination, true);
                        }

                        done++;
                        if (total > 0)
                        {
                            int percent = (int)Math.Min(100, (done * 100L) / total);
                            progress(percent, "Extraction des fichiers " + done + "/" + total);
                        }
                    }
                }
            }

            File.WriteAllText(
                Path.Combine(temp, ".complete"),
                hash,
                new UTF8Encoding(false));

            if (Directory.Exists(appDir))
            {
                Directory.Delete(appDir, true);
            }
            Directory.Move(temp, appDir);
        }
        catch
        {
            try
            {
                if (Directory.Exists(temp))
                {
                    Directory.Delete(temp, true);
                }
            }
            catch
            {
            }
            throw;
        }
    }

    private static string GetPayloadHash(Assembly assembly)
    {
        string hash = ReadMeta(assembly, "payload_sha256");
        if (!string.IsNullOrEmpty(hash) && hash.Length >= 16)
        {
            StringBuilder clean = new StringBuilder();
            for (int i = 0; i < hash.Length && clean.Length < 32; i++)
            {
                char c = hash[i];
                if ((c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F'))
                {
                    clean.Append(char.ToLowerInvariant(c));
                }
            }
            if (clean.Length >= 16)
            {
                return clean.ToString();
            }
        }

        // Fallback for a payload built without the metadata resource.
        using (Stream stream = assembly.GetManifestResourceStream(PayloadResource))
        {
            if (stream == null)
            {
                throw new InvalidOperationException("Paquet embarque introuvable.");
            }
            using (SHA256 sha = SHA256.Create())
            {
                byte[] bytes = sha.ComputeHash(stream);
                StringBuilder hex = new StringBuilder(bytes.Length * 2);
                for (int i = 0; i < bytes.Length; i++)
                {
                    hex.Append(bytes[i].ToString("x2"));
                }
                return hex.ToString();
            }
        }
    }

    private static string ReadMeta(Assembly assembly, string key)
    {
        using (Stream stream = assembly.GetManifestResourceStream(MetaResource))
        {
            if (stream == null)
            {
                return null;
            }
            using (StreamReader reader = new StreamReader(stream, Encoding.UTF8))
            {
                string line;
                while ((line = reader.ReadLine()) != null)
                {
                    int separator = line.IndexOf('=');
                    if (separator > 0 &&
                        string.Equals(line.Substring(0, separator).Trim(), key, StringComparison.OrdinalIgnoreCase))
                    {
                        return line.Substring(separator + 1).Trim();
                    }
                }
            }
        }
        return null;
    }

    private sealed class SplashForm : Form
    {
        private readonly Label status;
        private readonly ProgressBar bar;

        public SplashForm(string message)
        {
            Text = "robotbotweb";
            FormBorderStyle = FormBorderStyle.FixedDialog;
            StartPosition = FormStartPosition.CenterScreen;
            MaximizeBox = false;
            MinimizeBox = false;
            ControlBox = false;
            ShowInTaskbar = true;
            ClientSize = new Size(440, 128);
            BackColor = Color.FromArgb(6, 7, 11);
            ForeColor = Color.FromArgb(238, 241, 247);
            Font = new Font("Segoe UI", 9F, FontStyle.Regular, GraphicsUnit.Point);

            try
            {
                Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
            }
            catch
            {
            }

            Label title = new Label();
            title.AutoSize = true;
            title.Text = "robotbotweb";
            title.Font = new Font("Segoe UI", 15F, FontStyle.Bold, GraphicsUnit.Point);
            title.ForeColor = Color.FromArgb(143, 178, 255);
            title.Location = new Point(20, 14);
            Controls.Add(title);

            status = new Label();
            status.AutoSize = false;
            status.Text = message;
            status.ForeColor = Color.FromArgb(130, 139, 157);
            status.Location = new Point(22, 54);
            status.Size = new Size(396, 20);
            Controls.Add(status);

            bar = new ProgressBar();
            bar.Minimum = 0;
            bar.Maximum = 100;
            bar.Style = ProgressBarStyle.Continuous;
            bar.Location = new Point(22, 82);
            bar.Size = new Size(396, 18);
            Controls.Add(bar);
        }

        public void SetProgress(int percent, string message)
        {
            if (IsDisposed)
            {
                return;
            }
            if (percent < 0) { percent = 0; }
            if (percent > 100) { percent = 100; }
            bar.Value = percent;
            status.Text = message;
        }
    }
}
