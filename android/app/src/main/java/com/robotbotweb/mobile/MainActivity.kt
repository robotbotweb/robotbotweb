package com.robotbotweb.mobile

import android.app.Activity
import android.app.AlertDialog
import android.content.BroadcastReceiver
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Color
import android.graphics.Typeface
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.text.InputType
import android.view.Gravity
import android.view.ViewGroup
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import android.widget.Toast
import org.mozilla.geckoview.AllowOrDeny
import org.mozilla.geckoview.GeckoPreferenceController
import org.mozilla.geckoview.GeckoResult
import org.mozilla.geckoview.GeckoRuntime
import org.mozilla.geckoview.GeckoRuntimeSettings
import org.mozilla.geckoview.GeckoSession
import org.mozilla.geckoview.GeckoView
import org.torproject.jni.TorService
import java.io.File
import java.io.PrintWriter
import java.io.StringWriter
import java.net.URLEncoder
import java.nio.charset.StandardCharsets

class MainActivity : Activity() {

    private lateinit var session: GeckoSession
    private lateinit var geckoView: GeckoView
    private lateinit var address: EditText
    private lateinit var torButton: Button
    private var torEnabled = false
    private var torState = "off"
    private var torStarting = false
    private var torPort = 9050
    private var torReceiver: BroadcastReceiver? = null
    private var startHtml = ""

    override fun attachBaseContext(base: Context) {
        super.attachBaseContext(base)
        try {
            val previous = Thread.getDefaultUncaughtExceptionHandler()
            Thread.setDefaultUncaughtExceptionHandler { thread, error ->
                saveCrash(thread.name, error)
                if (previous != null) {
                    previous.uncaughtException(thread, error)
                } else {
                    android.os.Process.killProcess(android.os.Process.myPid())
                    System.exit(10)
                }
            }
        } catch (_: Throwable) {
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        try {
            val prefs = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            torEnabled = prefs.getBoolean(KEY_TOR, false)
            startHtml = try {
                assets.open("start.html").bufferedReader().use { it.readText() }
            } catch (e: Exception) {
                FALLBACK_HTML
            }

            buildUi()
            registerTorReceiver()
            startGecko()

            val launchPage = intent?.data?.toString()
            val startContent = {
                if (!launchPage.isNullOrBlank()) {
                    loadUrl(normalize(launchPage))
                } else {
                    home()
                }
            }

            if (torEnabled) {
                enableTor(startContent)
            } else {
                setTorState("off")
                startContent()
            }

            if (!prefs.getBoolean(KEY_ASKED, false)) {
                prefs.edit().putBoolean(KEY_ASKED, true).apply()
                askFirstRun()
            }
        } catch (error: Throwable) {
            showFatalError(error)
        }
    }

    override fun onDestroy() {
        try {
            if (torReceiver != null) {
                unregisterReceiver(torReceiver)
                torReceiver = null
            }
        } catch (_: Throwable) {
        }
        super.onDestroy()
    }

    private fun saveCrash(threadName: String, error: Throwable) {
        try {
            val sw = StringWriter()
            error.printStackTrace(PrintWriter(sw))
            File(filesDir, "crash.txt").writeText("Thread: $threadName\n${sw.toString()}")
        } catch (_: Throwable) {
        }
    }

    private fun showFatalError(error: Throwable) {
        saveCrash("main", error)
        val saved = try {
            val f = File(filesDir, "crash.txt")
            if (f.exists()) f.readText() else ""
        } catch (_: Throwable) {
            ""
        }
        val sw = StringWriter()
        error.printStackTrace(PrintWriter(sw))
        val report = (if (saved.isNotBlank()) saved else sw.toString()).take(6000)

        val scroll = ScrollView(this)
        val box = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(BG)
            setPadding(dp(20), dp(28), dp(20), dp(28))
        }
        box.addView(TextView(this).apply {
            text = "robotbotweb n'a pas pu démarrer"
            textSize = 21f
            setTextColor(TEXT)
            setTypeface(null, Typeface.BOLD)
        })
        box.addView(TextView(this).apply {
            text = "Un problème a été détecté. Tu peux réessayer ou copier le rapport ci-dessous."
            textSize = 14f
            setTextColor(DIM)
            setPadding(0, dp(8), 0, dp(16))
        })
        box.addView(TextView(this).apply {
            text = report
            textSize = 10f
            setTextColor(ACCENT)
            setBackgroundColor(0xFF101622.toInt())
            setPadding(dp(10), dp(10), dp(10), dp(10))
        })
        val copy = Button(this).apply {
            text = "Copier le rapport"
            isAllCaps = false
            textSize = 14f
            setTextColor(BG)
            setBackgroundColor(ACCENT)
            setPadding(dp(12), dp(12), dp(12), dp(12))
            setOnClickListener {
                try {
                    val cm = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                    cm.setPrimaryClip(ClipData.newPlainText("rapport robotbotweb", report))
                    Toast.makeText(this@MainActivity, "Rapport copié.", Toast.LENGTH_SHORT).show()
                } catch (_: Throwable) {
                    Toast.makeText(this@MainActivity, "Copie impossible.", Toast.LENGTH_SHORT).show()
                }
            }
        }
        val retry = Button(this).apply {
            text = "Réessayer"
            isAllCaps = false
            textSize = 14f
            setTextColor(TEXT)
            setBackgroundColor(OFF_BG)
            setPadding(dp(12), dp(12), dp(12), dp(12))
            setOnClickListener { recreate() }
        }
        box.addView(copy)
        box.addView(retry)
        scroll.addView(box)
        setContentView(scroll)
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
            text = "v1.0.7 mobile"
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
            text = "⌂ Accueil"
            textSize = 13f
            isAllCaps = false
            setTextColor(TEXT)
            setBackgroundColor(Color.TRANSPARENT)
            setPadding(dp(10), dp(10), dp(10), dp(10))
            setOnClickListener { home() }
        }
        bar.addView(address, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f))
        bar.addView(go)
        bar.addView(home)
        root.addView(bar)

        geckoView = GeckoView(this)
        root.addView(geckoView, LinearLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f
        ))
        setContentView(root)
    }

    private fun startGecko() {
        val config = File(filesDir, "geckoview-config.yaml")
        writeConfig(config)

        val runtime = try {
            val builder = GeckoRuntimeSettings.Builder()
                .configFilePath(config.absolutePath)
                .javaScriptEnabled(true)
            GeckoRuntime.create(applicationContext, builder.build())
        } catch (error: Throwable) {
            saveCrash("gecko-config", error)
            GeckoRuntime.create(applicationContext)
        }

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

        session.open(runtime)
        geckoView.setSession(session)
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
        // Le proxy est applique a chaud via GeckoPreferenceController.
        // Au demarrage on part sans proxy pour ne jamais laisser fuir une requete
        // avant que le daemon Tor natif soit pret.
        out.append("  network.proxy.type: 0\n")
        file.writeText(out.toString())
    }

    private fun setTorState(state: String) {
        torState = state
        runOnUiThread { updateTorButton() }
    }

    private fun updateTorButton() {
        val (label, bg, fg) = when (torState) {
            "on" -> Triple(getString(R.string.tor_on), ON_BG, ON_TEXT)
            "starting" -> Triple(getString(R.string.tor_starting), START_BG, START_TEXT)
            "error" -> Triple(getString(R.string.tor_error), ERR_BG, ERR_TEXT)
            else -> Triple(getString(R.string.tor_off), OFF_BG, OFF_TEXT)
        }
        torButton.text = label
        torButton.setTextColor(fg)
        torButton.setBackgroundColor(bg)
        torButton.contentDescription = label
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
        session.load(
            GeckoSession.Loader().data(
                startHtml.toByteArray(StandardCharsets.UTF_8),
                "text/html"
            )
        )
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

    private fun registerTorReceiver() {
        val filter = IntentFilter().apply {
            addAction(TorService.ACTION_STATUS)
            addAction(TorService.ACTION_ERROR)
        }
        torReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                when (intent.action) {
                    TorService.ACTION_STATUS -> when (intent.getStringExtra(TorService.EXTRA_STATUS)) {
                        TorService.STATUS_ON -> {
                            if (torEnabled) setTorState("on")
                        }
                        TorService.STATUS_STARTING -> {
                            if (torEnabled) setTorState("starting")
                        }
                        TorService.STATUS_OFF, TorService.STATUS_STOPPING -> {
                            if (!torEnabled) setTorState("off")
                            else if (!torStarting) setTorState("error")
                        }
                    }
                    TorService.ACTION_ERROR -> {
                        val msg = intent.getStringExtra(Intent.EXTRA_TEXT) ?: "Erreur Tor"
                        saveCrash("tor-service", RuntimeException(msg))
                        if (torEnabled) setTorState("error")
                    }
                }
            }
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(torReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                registerReceiver(torReceiver, filter)
            }
        } catch (error: Throwable) {
            saveCrash("tor-receiver", error)
            torReceiver = null
        }
    }

    private fun prepareTorFiles() {
        val torrc = TorService.getTorrc(this)
        torrc.parentFile?.mkdirs()
        torrc.writeText("# robotbotweb native Tor\n")
    }

    private fun enableTor(onReady: () -> Unit) {
        if (torStarting) return
        torStarting = true
        torEnabled = true
        getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit().putBoolean(KEY_TOR, true).apply()
        setTorState("starting")
        Toast.makeText(this, "Tor intégré en cours de démarrage…", Toast.LENGTH_SHORT).show()
        try {
            prepareTorFiles()
            startService(Intent(this, TorService::class.java))
        } catch (error: Throwable) {
            saveCrash("tor-start", error)
            torStarting = false
            setTorState("error")
            onReady()
            showTorFailure()
            return
        }
        Thread {
            val deadline = System.currentTimeMillis() + 20000
            var port = -1
            while (System.currentTimeMillis() < deadline) {
                try {
                    port = TorService.socksPort
                } catch (_: Throwable) {
                }
                if (port > 0) break
                Thread.sleep(200)
            }
            runOnUiThread {
                if (port > 0) {
                    torPort = port
                    applyTorProxy(port) {
                        torStarting = false
                        onReady()
                        Handler(Looper.getMainLooper()).postDelayed({
                            try {
                                session.reload()
                            } catch (_: Throwable) {
                            }
                        }, 500)
                    }
                } else {
                    torStarting = false
                    setTorState("error")
                    onReady()
                    showTorFailure()
                }
            }
        }.start()
    }

    private fun applyTorProxy(port: Int, onApplied: () -> Unit) {
        val user = GeckoPreferenceController.PREF_BRANCH_USER
        try {
            GeckoPreferenceController.setGeckoPref("network.proxy.type", 1, user)
            GeckoPreferenceController.setGeckoPref("network.proxy.socks", "127.0.0.1", user)
            GeckoPreferenceController.setGeckoPref("network.proxy.socks_port", port, user)
            GeckoPreferenceController.setGeckoPref("network.proxy.socks_version", 5, user)
            GeckoPreferenceController.setGeckoPref("network.proxy.socks_remote_dns", true, user)
            GeckoPreferenceController.setGeckoPref("network.proxy.no_proxies_on", "", user)
            GeckoPreferenceController.setGeckoPref("network.proxy.failover_direct", false, user)
            Handler(Looper.getMainLooper()).postDelayed(onApplied, 500)
        } catch (error: Throwable) {
            saveCrash("tor-proxy", error)
            torStarting = false
            setTorState("error")
            showTorFailure()
        }
    }

    private fun disableTor() {
        torStarting = false
        torEnabled = false
        getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit().putBoolean(KEY_TOR, false).apply()
        try {
            stopService(Intent(this, TorService::class.java))
        } catch (_: Throwable) {
        }
        setTorState("off")
        val user = GeckoPreferenceController.PREF_BRANCH_USER
        try {
            GeckoPreferenceController.setGeckoPref("network.proxy.type", 0, user).accept {
                runOnUiThread {
                    for (name in PROXY_PREFS) {
                        try {
                            GeckoPreferenceController.clearGeckoUserPref(name)
                        } catch (_: Throwable) {
                        }
                    }
                    try {
                        session.reload()
                    } catch (_: Throwable) {
                    }
                }
            }
        } catch (_: Throwable) {
        }
        Toast.makeText(this, "Tor désactivé.", Toast.LENGTH_SHORT).show()
    }

    private fun showTorFailure() {
        if (!torEnabled || isFinishing) return
        AlertDialog.Builder(this)
            .setTitle("Tor n'a pas pu démarrer")
            .setMessage("Le réseau Tor intégré n'a pas répondu. Tu peux réessayer ou naviguer sans Tor.")
            .setPositiveButton("Réessayer") { _, _ -> enableTor {} }
            .setNegativeButton("Sans Tor") { _, _ -> disableTor() }
            .setCancelable(false)
            .show()
    }

    private fun onTorClick() {
        if (torStarting || torState == "starting") {
            AlertDialog.Builder(this)
                .setTitle("Tor démarre")
                .setMessage("Le réseau Tor intégré se connecte. Tu peux annuler et naviguer sans Tor.")
                .setPositiveButton("Annuler Tor") { _, _ -> disableTor() }
                .setNegativeButton("Attendre", null)
                .show()
        } else if (torEnabled) {
            AlertDialog.Builder(this)
                .setTitle("Désactiver Tor ?")
                .setMessage("Le trafic repart en connexion directe, sans redémarrage.")
                .setPositiveButton("Désactiver") { _, _ -> disableTor() }
                .setNegativeButton("Annuler", null)
                .show()
        } else {
            AlertDialog.Builder(this)
                .setTitle("Activer Tor intégré")
                .setMessage("Tor tourne directement dans robotbotweb, sans Orbot et sans redémarrage.")
                .setPositiveButton("Activer Tor") { _, _ -> enableTor {} }
                .setNegativeButton("Annuler", null)
                .show()
        }
    }

    private fun askFirstRun() {
        AlertDialog.Builder(this)
            .setTitle("Bienvenue sur robotbotweb")
            .setMessage("Veux-tu activer Tor intégré au démarrage ? Pas besoin d'Orbot. Tu pourras toujours changer plus tard avec le bouton TOR.")
            .setPositiveButton("Oui, activer Tor") { _, _ -> enableTor {} }
            .setNegativeButton("Non, sans Tor") { _, _ ->
                Toast.makeText(this, "Tor reste désactivé.", Toast.LENGTH_SHORT).show()
            }
            .setCancelable(false)
            .show()
    }

    companion object {
        private const val PREFS = "robotbotweb"
        private const val KEY_TOR = "tor_enabled"
        private const val KEY_ASKED = "first_run_done"
        private const val DDG = "https://duckduckgo.com/?q="
        private val PROXY_PREFS = listOf(
            "network.proxy.socks",
            "network.proxy.socks_port",
            "network.proxy.socks_version",
            "network.proxy.socks_remote_dns",
            "network.proxy.no_proxies_on",
            "network.proxy.failover_direct"
        )

        private val BG = 0xFF06070B.toInt()
        private val HEADER = 0xFF0B0F17.toInt()
        private val TEXT = 0xFFEEF1F7.toInt()
        private val DIM = 0xFF828B9D.toInt()
        private val ACCENT = 0xFF8FB2FF.toInt()
        private val ON_BG = 0xFF123D28.toInt()
        private val ON_TEXT = 0xFF6EE7A8.toInt()
        private val OFF_BG = 0xFF242A38.toInt()
        private val OFF_TEXT = 0xFFFF9F9F.toInt()
        private val START_BG = 0xFF23324D.toInt()
        private val START_TEXT = 0xFF8FB2FF.toInt()
        private val ERR_BG = 0xFF4A1E20.toInt()
        private val ERR_TEXT = 0xFFFF9F9F.toInt()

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
