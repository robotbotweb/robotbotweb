// ============================================================================
// robotbotweb - profile hardening
// Applied on every startup from <profile>/user.js by Firefox.
// Source of truth: this file. Edit it, then re-run build.ps1.
// Values changed in about:config are overwritten at next start by design.
// Inspired by the Arkenfox project (https://github.com/arkenfox/user.js),
// trimmed and tuned for robotbotweb. No warranty; check your own threat model.
// ============================================================================

// ----------------------------------------------------------------------------
// 1. Startup / UI : surface minimale, pas de pages "sponsorisées"
// ----------------------------------------------------------------------------
user_pref("browser.startup.page", 1);
user_pref("browser.startup.homepage", "about:newtab");
user_pref("browser.startup.homepage_override.mstone", "ignore");
user_pref("browser.startup.homepage_welcome_url", "");
user_pref("browser.startup.homepage_welcome_url.additional", "");
user_pref("browser.aboutwelcome.enabled", false);
user_pref("browser.newtabpage.enabled", true);
user_pref("browser.newtabpage.activity-stream.selfLoading.enabled", false);
user_pref("browser.newtab.preload", false);
user_pref("browser.shell.checkDefaultBrowser", false);
user_pref("browser.uidensity", 1);
user_pref("browser.compactmode.show", true);
user_pref("browser.urlbar.trimURLs", false);
user_pref("browser.tabs.firefox-view", false);

// New Tab / Discovery / sponsored content
user_pref("browser.newtabpage.activity-stream.showSponsored", false);
user_pref("browser.newtabpage.activity-stream.showSponsoredTopSites", false);
user_pref("browser.newtabpage.activity-stream.feeds.section.topstories", false);
user_pref("browser.newtabpage.activity-stream.feeds.system.topstories", false);
user_pref("browser.newtabpage.activity-stream.feeds.snippets", false);
user_pref("browser.newtabpage.activity-stream.feeds.topsites", false);
user_pref("browser.newtabpage.activity-stream.feeds.telemetry", false);
user_pref("browser.newtabpage.activity-stream.telemetry", false);
user_pref("browser.newtabpage.activity-stream.discoverystream.enabled", false);
user_pref("browser.newtabpage.activity-stream.default.sites", "");
user_pref("browser.newtabpage.activity-stream.improvesearch.handoffToAwesomebar", false);
user_pref("browser.newtabpage.activity-stream.asrouter.userprefs.cfr.addons", false);
user_pref("browser.newtabpage.activity-stream.asrouter.userprefs.cfr.features", false);
user_pref("browser.topsites.contile.enabled", false);
user_pref("browser.discovery.enabled", false);

// ----------------------------------------------------------------------------
// 2. Télémétrie / études / rapports : tout couper
// ----------------------------------------------------------------------------
user_pref("datareporting.policy.dataSubmissionEnabled", false);
user_pref("datareporting.healthreport.uploadEnabled", false);
user_pref("datareporting.usage.uploadEnabled", false);
user_pref("toolkit.telemetry.enabled", false);
user_pref("toolkit.telemetry.unified", false);
user_pref("toolkit.telemetry.archive.enabled", false);
user_pref("toolkit.telemetry.shutdownPingSender.enabled", false);
user_pref("toolkit.telemetry.server", "");
user_pref("toolkit.coverage.enabled", false);
user_pref("toolkit.coverage.endpoint.base", "");
user_pref("browser.ping-centre.telemetry", false);
user_pref("app.shield.optoutstudies.enabled", false);
user_pref("app.normandy.enabled", false);
user_pref("app.normandy.api_url", "");
user_pref("browser.crashReports.unsubmittedCheck.enabled", false);
user_pref("browser.crashReports.unsubmittedCheck.autoSubmit2", false);
user_pref("browser.tabs.crashReporting.sendReport", false);
user_pref("extensions.webcompat-reporter.enabled", false);
user_pref("browser.region.update.enabled", false);
user_pref("browser.region.network.url", "");
user_pref("network.trr.confirmation_telemetry_enabled", false);
// Privacy-Preserving Attribution (aggregated ad measurement)
user_pref("dom.private-attribution.enabled", false);
user_pref("dom.private-attribution.submission.enabled", false);

// ----------------------------------------------------------------------------
// 3. Recherche : aucune suggestion envoyée au moteur
// ----------------------------------------------------------------------------
user_pref("browser.search.suggest.enabled", false);
user_pref("browser.search.suggest.enabled.private", false);
user_pref("browser.search.update", false);
user_pref("browser.urlbar.suggest.searches", false);
user_pref("browser.urlbar.suggest.trending", false);
user_pref("browser.urlbar.suggest.recentsearches", false);
user_pref("browser.urlbar.showSearchSuggestionsFirst", false);
user_pref("browser.urlbar.quicksuggest.enabled", false);
user_pref("browser.urlbar.quicksuggest.dataCollection.enabled", false);
user_pref("browser.urlbar.suggest.quicksuggest.nonsponsored", false);
user_pref("browser.urlbar.suggest.quicksuggest.sponsored", false);
user_pref("browser.urlbar.suggest.topsites", false);
user_pref("browser.urlbar.speculativeConnect.enabled", false);
user_pref("browser.places.speculativeConnect.enabled", false);

// ----------------------------------------------------------------------------
// 4. Comptes, sync, Pocket, IA : services désactivés
// ----------------------------------------------------------------------------
user_pref("identity.fxaccounts.enabled", false);
user_pref("services.sync.enabled", false);
user_pref("extensions.pocket.enabled", false);
user_pref("extensions.pocket.site", "");
user_pref("browser.ml.enable", false);
user_pref("browser.ml.chat.enabled", false);
user_pref("browser.ml.chat.page", false);
user_pref("browser.ml.linkPreview.enabled", false);
user_pref("browser.tabs.groups.smart.enabled", false);
user_pref("browser.translations.enable", false);

// ----------------------------------------------------------------------------
// 5. Mots de passe / formulaires / autofill : rien n'est mémorisé
// ----------------------------------------------------------------------------
user_pref("signon.rememberSignons", false);
user_pref("signon.autofillForms", false);
user_pref("signon.formlessCapture.enabled", false);
user_pref("signon.management.page.breach-alerts.enabled", false);
user_pref("browser.formfill.enable", false);
user_pref("extensions.formautofill.addresses.enabled", false);
user_pref("extensions.formautofill.creditCards.enabled", false);
user_pref("browser.sessionstore.privacy_level", 2);
user_pref("browser.sessionstore.resume_from_crash", false);

// ----------------------------------------------------------------------------
// 6. Cookies / tracking / fingerprinting
// ----------------------------------------------------------------------------
user_pref("browser.contentblocking.category", "strict");
user_pref("network.cookie.cookieBehavior", 5);
user_pref("network.cookie.cookieBehavior.optInPartitioning", true);
user_pref("privacy.trackingprotection.enabled", true);
user_pref("privacy.trackingprotection.socialtracking.enabled", true);
user_pref("privacy.trackingprotection.cryptomining.enabled", true);
user_pref("privacy.trackingprotection.fingerprinting.enabled", true);
user_pref("privacy.trackingprotection.emailtracking.enabled", true);
user_pref("privacy.trackingprotection.lower_network_priority", true);
user_pref("privacy.annotate_channels.strict_list.enabled", true);
user_pref("privacy.socialtracking.block_cookies.enabled", true);
user_pref("privacy.fingerprintingProtection", true);
user_pref("privacy.fingerprintingProtection.pbmode", true);
user_pref("privacy.donottrackheader.enabled", true);
user_pref("privacy.globalprivacycontrol.enabled", true);
user_pref("privacy.query_stripping.enabled", true);
user_pref("privacy.query_stripping.strip_on_share.enabled", true);
// RFP is aggressive: enable it in private windows only, so normal browsing stays usable.
user_pref("privacy.resistFingerprinting.pbmode", true);
user_pref("privacy.resistFingerprinting.block_mozAddonManager", true);
// Uncomment the next line for maximum anti-fingerprinting (breaks some sites):
// user_pref("privacy.resistFingerprinting", true);

// Referrer: full URL only same-origin, trimmed cross-origin
user_pref("network.http.referer.XOriginPolicy", 2);
user_pref("network.http.referer.XOriginTrimmingPolicy", 2);

// ----------------------------------------------------------------------------
// 7. Réseau : limiter les requêtes "spéculatives" et les fuites
// ----------------------------------------------------------------------------
user_pref("network.dns.disablePrefetch", true);
user_pref("network.dns.disablePrefetchFromHTTPS", true);
user_pref("network.prefetch-next", false);
user_pref("network.predictor.enabled", false);
user_pref("network.predictor.enable-prefetch", false);
user_pref("network.http.speculative-parallel-limit", 0);
user_pref("network.connectivity-service.enabled", false);
user_pref("network.captive-portal-service.enabled", false);
// DoH is OFF by default: DNS still goes to your system resolver.
// To enable DoH, set network.trr.mode to 3 and network.trr.uri to a resolver you trust.
user_pref("network.trr.mode", 0);
user_pref("browser.send_pings", false);
user_pref("browser.send_pings.require_same_host", true);
// WebRTC: avoid leaking local addresses without breaking calls entirely
user_pref("media.peerconnection.ice.default_address_only", true);
user_pref("media.peerconnection.ice.proxy_only_if_behind_proxy", true);
user_pref("media.autoplay.default", 5);
user_pref("media.autoplay.blocking_policy", 2);

// ----------------------------------------------------------------------------
// 8. APIs qui exposent des informations sur la machine
// ----------------------------------------------------------------------------
user_pref("dom.battery.enabled", false);
user_pref("dom.gamepad.enabled", false);
user_pref("device.sensors.enabled", false);
user_pref("geo.enabled", false);
user_pref("beacon.enabled", false);
user_pref("dom.push.enabled", false);
user_pref("dom.push.connection.enabled", false);
user_pref("browser.uitour.enabled", false);
// Safe Browsing: keep local blocklists, stop remote download lookups.
user_pref("browser.safebrowsing.downloads.remote.enabled", false);

// ----------------------------------------------------------------------------
// 9. Téléchargements : demande où sauvegarder, pas de trace Windows
// ----------------------------------------------------------------------------
user_pref("browser.download.useDownloadDir", false);
user_pref("browser.download.manager.addToRecentDocs", false);
user_pref("browser.download.start_downloads_in_tmp_dir", true);
user_pref("browser.helperApps.deleteTempFileOnExit", true);

// ----------------------------------------------------------------------------
// 10. Nettoyage à la fermeture (le profil ne garde rien)
// ----------------------------------------------------------------------------
user_pref("privacy.sanitize.sanitizeOnShutdown", true);
user_pref("privacy.sanitize.timeSpan", 0);
user_pref("privacy.clearOnShutdown.cache", true);
user_pref("privacy.clearOnShutdown.cookies", true);
user_pref("privacy.clearOnShutdown.downloads", true);
user_pref("privacy.clearOnShutdown.formdata", true);
user_pref("privacy.clearOnShutdown.history", true);
user_pref("privacy.clearOnShutdown.offlineApps", true);
user_pref("privacy.clearOnShutdown.sessions", true);
user_pref("privacy.clearOnShutdown_v2.cache", true);
user_pref("privacy.clearOnShutdown_v2.cookiesAndStorage", true);
user_pref("privacy.clearOnShutdown_v2.browsingHistoryAndDownloads", true);
user_pref("privacy.clearOnShutdown_v2.historyFormDataAndDownloads", true);
user_pref("privacy.clearOnShutdown_v2.formdata", true);

// ----------------------------------------------------------------------------
// 11. Mises à jour / extensions : contrôle manuel
// ----------------------------------------------------------------------------
user_pref("app.update.auto", false);
user_pref("app.update.enabled", false);
user_pref("app.update.background.scheduling.enabled", false);
user_pref("extensions.update.enabled", false);
user_pref("extensions.update.autoUpdateDefault", false);
user_pref("extensions.autoDisableScopes", 15);
user_pref("extensions.htmlaboutaddons.recommendations.enabled", false);

// ----------------------------------------------------------------------------
// 12. Confort "hacker" : conteneurs et DevTools restent disponibles
// ----------------------------------------------------------------------------
user_pref("privacy.userContext.enabled", true);
user_pref("privacy.userContext.ui.enabled", true);
user_pref("devtools.chrome.enabled", true);
user_pref("devtools.debugger.remote-enabled", true);
