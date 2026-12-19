package com.robotbotweb.mobile

import android.app.Activity
import android.app.AlarmManager
import android.app.AlertDialog
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.Typeface
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.text.InputType
import android.view.Gravity
import android.view.ViewGroup
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast
import org.mozilla.geckoview.AllowOrDeny
import org.mozilla.geckoview.GeckoResult
import org.mozilla.geckoview.GeckoRuntime
import org.mozilla.geckoview.GeckoRuntimeSettings
import org.mozilla.geckoview.GeckoSession
import org.mozilla.geckoview.GeckoView
import java.io.File
import java.net.URLEncoder

class MainActivity : Activity() {

    private lateinit var session: GeckoSession
    private lateinit var address: EditText
    private lateinit var torButton: Button
    private var torEnabled = false
    private var startHtml = ""

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val prefs = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        torEnabled = prefs.getBoolean(KEY_TOR, false)
        startHtml = try {
            assets.open("start.html").bufferedReader().use { it.readText() }
        } catch (e: Exception) {
            FALLBACK_HTML
        }

        buildUi()
        startGecko()

        val data = intent?.data?.toString()
        if (!data.isNullOrBlank()) {
            loadUrl(normalize(data))
        } else {
            home()
        }

        if (!prefs.getBoolean(KEY_ASKED, false)) {
            prefs.edit().putBoolean(KEY_ASKED, true).apply()
            askFirstRun()
        }
    }

    private fun dp(value: Int): Int = (value * resources.displayMetrics.density).toInt()

    private fun buildUi() {
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(BG)
        }

        val header = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(HEADER)
        }

        val brandRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(14), dp(12), dp(14), dp(2))
        }
        val brand = TextView(this).apply {
            text = "robotbotweb"
            textSize = 17f
            setTextColor(TEXT)
            setTypeface(null, Typeface.BOLD)
        }
        val version = TextView(this).apply {
            text = "v1.0 mobile"
            textSize = 11f
            setTextColor(ACCENT)
            setPadding(dp(8), 0, 0, 0)
        }
        brandRow.addView(brand, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f))
        brandRow.addView(version)
        header.addView(brandRow)

        torButton = Button(this).apply {
            textSize = 15f
            isAllCaps = false
            typeface = Typeface.DEFAULT_BOLD
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, dp(56)
            ).apply { setMargins(dp(12), dp(4), dp(12), dp(10)) }
            setOnClickListener { onTorClick() }
        }
        updateTorButton()
        header.addView(torButton)
        root.addView(header)

        val bar = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setBackgroundColor(HEADER)
            setPadding(dp(10), dp(6), dp(10), dp(10))
        }
        address = EditText(this).apply {
            hint = getString(R.string.address_hint)
            inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_URI
            isSingleLine = true
            setTextColor(TEXT)
            setHintTextColor(DIM)
            setBackgroundColor(Color.TRANSPARENT)
            setOnEditorActionListener { _, _, _ -> onSearch(); true }
            setOnKeyListener { _, keyCode, event ->
                if (keyCode == android.view.KeyEvent.KEYCODE_ENTER && event.action == android.view.KeyEvent.ACTION_UP) {
                    onSearch()
                    true
                } else false
            }
        }
        val go = Button(this).apply {
            text = "GO"
            textSize = 13f
            isAllCaps = false
            setTextColor(BG)
            setBackgroundColor(ACCENT)
            setPadding(dp(14), dp(10), dp(14), dp(10))
            setOnClickListener { onSearch() }
        }
        val home = Button(this).apply {
            text = "⌂"
            textSize = 18f
            setTextColor(TEXT)
            setBackgroundColor(Color.TRANSPARENT)
            setPadding(dp(12), dp(10), dp(12), dp(10))
            setOnClickListener { home() }
        }
        bar.addView(address, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f))
        bar.addView(go)
        bar.addView(home)
        root.addView(bar)

        val geckoView = GeckoView(this)
        session = GeckoSession()

        session.setProgressDelegate(object : GeckoSession.ProgressDelegate {
            override fun onPageStart(session: GeckoSession, uri: String) {
                runOnUiThread {
                    if (!uri.startsWith("data:") && !uri.startsWith("about:")) {
                        address.setText(uri)
                    } else {
                        address.setText("")
                    }
                }
            }
        })

        session.setNavigationDelegate(object : GeckoSession.NavigationDelegate {
            override fun onLoadRequest(
                session: GeckoSession,
                request: GeckoSession.NavigationDelegate.LoadRequest
            ): GeckoResult<AllowOrDeny>? {
                val clean = rewriteToDuckDuckGo(request.uri)
                if (clean != null && clean != request.uri) {
                    session.load(GeckoSession.Loader().uri(clean))
                    return GeckoResult.fromValue(AllowOrDeny.DENY)
                }
                return null
            }
        })

        root.addView(geckoView, LinearLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f
        ))
        setContentView(root)

        geckoView.setSession(session)
    }

    private fun startGecko() {
        val config = File(filesDir, "geckoview-config.yaml")
        writeConfig(config)

        val builder = GeckoRuntimeSettings.Builder()
            .configFilePath(config.absolutePath)
            .javaScriptEnabled(true)

        val runtime = GeckoRuntime.create(applicationContext, builder.build())
        session.open(runtime)
    }

    private fun writeConfig(file: File) {
        val out = StringBuilder()
        out.append("prefs:\n")
        out.append("  toolkit.telemetry.enabled: false\n")
        out.append("  datareporting.healthreport.uploadEnabled: false\n")
        out.append("  browser.search.region: \"FR\"\n")
        out.append("  network.dns.disablePrefetch: true\n")
        out.append("  network.http.speculative-parallel-limit: 0\n")
        out.append("  media.peerconnection.ice.default_address_only: true\n")
        out.append("  media.peerconnection.ice.no_host: true\n")
        out.append("  dom.battery.enabled: false\n")
        out.append("  geo.enabled: false\n")
        if (torEnabled) {
            out.append("  network.proxy.type: 1\n")
            out.append("  network.proxy.socks: \"127.0.0.1\"\n")
            out.append("  network.proxy.socks_port: 9050\n")
            out.append("  network.proxy.socks_version: 5\n")
            out.append("  network.proxy.socks_remote_dns: true\n")
        } else {
            out.append("  network.proxy.type: 0\n")
        }
        file.writeText(out.toString())
    }

    private fun updateTorButton() {
        if (torEnabled) {
            torButton.text = getString(R.string.tor_on)
            torButton.setTextColor(ON_TEXT)
            torButton.setBackgroundColor(ON_BG)
            torButton.contentDescription = getString(R.string.tor_on)
        } else {
            torButton.text = getString(R.string.tor_off)
            torButton.setTextColor(OFF_TEXT)
            torButton.setBackgroundColor(OFF_BG)
            torButton.contentDescription = getString(R.string.tor_off)
        }
    }

    private fun onSearch() {
        val raw = address.text.toString().trim()
        if (raw.isEmpty()) {
            home()
            return
        }
        loadUrl(normalize(raw))
    }

    private fun loadUrl(url: String) {
        address.setText(url)
        session.load(GeckoSession.Loader().uri(url))
    }

    private fun home() {
        address.setText("")
        session.load(GeckoSession.Loader().data(startHtml, "text/html"))
    }

    private fun normalize(raw: String): String {
        val value = raw.trim()
        if (value.isEmpty()) return DDG
        val lower = value.lowercase()
        if (lower.startsWith("http://") || lower.startsWith("https://") ||
            lower.startsWith("about:") || lower.startsWith("data:")
        ) return value
        if (value.contains('.') && !value.contains(' ')) return "https://$value"
        return DDG + URLEncoder.encode(value, "UTF-8")
    }

    private fun rewriteToDuckDuckGo(uri: String): String? {
        val parsed = try {
            Uri.parse(uri)
        } catch (e: Exception) {
            return null
        }
        val host = (parsed.host ?: "").lowercase()
        if (host.isEmpty()) return null
        val allowed = listOf("play.google.com", "f-droid.org", "github.com", "duckduckgo.com")
        if (allowed.any { host == it || host.endsWith(".$it") }) return null
        val blocked = listOf(
            "google.", "bing.", "yahoo.", "ecosia.", "qwant.",
            "startpage.", "aol.", "brave.com/search", "search."
        )
        if (!blocked.any { host.contains(it) }) return null
        val query = listOf("q", "query", "search", "p")
            .mapNotNull { parsed.getQueryParameter(it) }
            .firstOrNull { it.isNotBlank() }
        return if (query.isNullOrBlank()) DDG else DDG + URLEncoder.encode(query, "UTF-8")
    }

    private fun orbotInstalled(): Boolean = try {
        packageManager.getApplicationInfo(ORBOT, 0)
        true
    } catch (e: PackageManager.NameNotFoundException) {
        false
    }

    private fun launchOrbot() {
        val intent = packageManager.getLaunchIntentForPackage(ORBOT)
        if (intent != null) {
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
        } else {
            installOrbot()
        }
    }

    private fun installOrbot() {
        AlertDialog.Builder(this)
            .setTitle("Orbot est nécessaire")
            .setMessage("robotbotweb utilise Orbot pour le réseau Tor. Installe l'application Orbot (gratuite), puis reviens ici.")
            .setPositiveButton("Google Play") { _, _ ->
                try {
                    startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=$ORBOT")))
                } catch (e: Exception) {
                    loadUrl("https://play.google.com/store/apps/details?id=$ORBOT")
                }
            }
            .setNeutralButton("F-Droid") { _, _ ->
                loadUrl("https://f-droid.org/packages/$ORBOT/")
            }
            .setNegativeButton("Plus tard", null)
            .show()
    }

    private fun onTorClick() {
        if (torEnabled) {
            AlertDialog.Builder(this)
                .setTitle("Désactiver Tor ?")
                .setMessage("Le navigateur va redémarrer sans le réseau Tor.")
                .setPositiveButton("Désactiver") { _, _ -> setTor(false) }
                .setNegativeButton("Annuler", null)
                .show()
        } else {
            activateTor()
        }
    }

    private fun activateTor() {
        if (!orbotInstalled()) {
            installOrbot()
            return
        }
        AlertDialog.Builder(this)
            .setTitle("Activer Tor")
            .setMessage("Orbot doit être lancé. robotbotweb va le démarrer, puis redémarrer avec TOR ACTIF.")
            .setPositiveButton("Activer Tor") { _, _ ->
                launchOrbot()
                setTor(true)
            }
            .setNegativeButton("Annuler", null)
            .show()
    }

    private fun askFirstRun() {
        AlertDialog.Builder(this)
            .setTitle("Bienvenue sur robotbotweb")
            .setMessage("Veux-tu que Tor soit activé au démarrage ? Tu pourras toujours changer plus tard avec le bouton TOR.")
            .setPositiveButton("Oui, activer Tor") { _, _ -> activateTor() }
            .setNegativeButton("Non, sans Tor") { _, _ ->
                Toast.makeText(this, "Tor reste désactivé.", Toast.LENGTH_SHORT).show()
            }
            .setCancelable(false)
            .show()
    }

    private fun setTor(enabled: Boolean) {
        getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit().putBoolean(KEY_TOR, enabled).apply()
        Toast.makeText(
            this,
            if (enabled) "Redémarrage avec TOR ACTIF…" else "Redémarrage sans Tor…",
            Toast.LENGTH_LONG
        ).show()
        restartApp()
    }

    private fun restartApp() {
        val intent = Intent(this, MainActivity::class.java)
        val flags = PendingIntent.FLAG_ONE_SHOT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        val pending = PendingIntent.getActivity(this, 77, intent, flags)
        val alarm = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarm.set(AlarmManager.RTC, System.currentTimeMillis() + 900, pending)
        finish()
        android.os.Process.killProcess(android.os.Process.myPid())
    }

    companion object {
        private const val PREFS = "robotbotweb"
        private const val KEY_TOR = "tor_enabled"
        private const val KEY_ASKED = "first_run_done"
        private const val ORBOT = "org.torproject.android"
        private const val DDG = "https://duckduckgo.com/?q="

        private val BG = 0xFF06070B.toInt()
        private val HEADER = 0xFF0B0F17.toInt()
        private val TEXT = 0xFFEEF1F7.toInt()
        private val DIM = 0xFF828B9D.toInt()
        private val ACCENT = 0xFF8FB2FF.toInt()
        private val ON_BG = 0xFF123D28.toInt()
        private val ON_TEXT = 0xFF6EE7A8.toInt()
        private val OFF_BG = 0xFF242A38.toInt()
        private val OFF_TEXT = 0xFFFF9F9F.toInt()

        private val FALLBACK_HTML = "<!DOCTYPE html><html><head><meta charset='utf-8'>" +
            "<meta name='viewport' content='width=device-width,initial-scale=1'>" +
            "<style>body{margin:0;background:#06070b;color:#eef1f7;font-family:system-ui;display:grid;" +
            "place-items:center;height:100vh;text-align:center}h1{color:#8fb2ff}" +
            "form{display:flex;gap:8px}input{padding:12px;border-radius:8px;border:1px solid #333;background:#101622;color:#fff}" +
            "button{padding:12px;border:0;border-radius:8px;background:#8fb2ff;color:#06070b;font-weight:bold}</style>" +
            "</head><body><div><h1>robotbotweb</h1><p>Le web, sans témoins.</p>" +
            "<form action='https://duckduckgo.com/'><input name='q' placeholder='Rechercher...'>" +
            "<button>Rechercher</button></form></div></body></html>"
    }
}
