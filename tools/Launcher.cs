using System;
using System.Diagnostics;
using System.IO;
using System.Text;
using System.Windows.Forms;

internal static class Program
{
    [STAThread]
    private static int Main(string[] args)
    {
        Application.EnableVisualStyles();

        string baseDir = AppDomain.CurrentDomain.BaseDirectory.TrimEnd(Path.DirectorySeparatorChar);
        string appDir = baseDir;
        string firefox = Path.Combine(Path.Combine(appDir, "firefox"), "firefox.exe");

        if (!File.Exists(firefox))
        {
            string nested = Path.Combine(Path.Combine(appDir, "build"), "robotbotweb");
            string nestedExe = Path.Combine(Path.Combine(nested, "firefox"), "firefox.exe");
            if (File.Exists(nestedExe))
            {
                appDir = nested;
                firefox = nestedExe;
            }
        }

        if (!File.Exists(firefox))
        {
            MessageBox.Show(
                "robotbotweb n'est pas encore construit.\n\n" +
                "Lance d'abord :\n  powershell -ExecutionPolicy Bypass -File build.ps1\n\n" +
                "Puis relance robotbotweb.exe.",
                "robotbotweb",
                MessageBoxButtons.OK,
                MessageBoxIcon.Error);
            return 1;
        }

        string profile = Path.Combine(appDir, "profile");
        Directory.CreateDirectory(profile);

        Environment.SetEnvironmentVariable("MOZ_CRASHREPORTER_DISABLE", "1");
        Environment.SetEnvironmentVariable("MOZ_CRASHREPORTER", "0");

        StringBuilder cmd = new StringBuilder();
        cmd.Append("-profile \"").Append(profile).Append('"');
        for (int i = 0; i < args.Length; i++)
        {
            cmd.Append(" \"").Append(args[i].Replace("\"", "\\\"")).Append('"');
        }

        try
        {
            ProcessStartInfo psi = new ProcessStartInfo();
            psi.FileName = firefox;
            psi.Arguments = cmd.ToString();
            psi.WorkingDirectory = appDir;
            psi.UseShellExecute = false;
            Process.Start(psi);
            return 0;
        }
        catch (Exception ex)
        {
            MessageBox.Show(
                "Impossible de lancer robotbotweb.\n\n" + ex.Message,
                "robotbotweb",
                MessageBoxButtons.OK,
                MessageBoxIcon.Error);
            return 1;
        }
    }
}
