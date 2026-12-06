# robotbotweb

[![Dernière version](https://img.shields.io/github/v/release/robotbotweb/robotbotweb?label=version&color=8fb2ff)](https://github.com/robotbotweb/robotbotweb/releases/latest)
[![Licence](https://img.shields.io/github/license/robotbotweb/robotbotweb?color=6ee7a8)](LICENSE)
[![Plateforme](https://img.shields.io/badge/plateforme-Windows%2010%2F11-0078d4)](#)
[![Kit presse](https://img.shields.io/badge/presse-kit-8fb2ff)](https://robotbotweb.github.io/robotbotweb/presse/)

**robotbotweb** est un navigateur Windows autonome, basé sur **Mozilla Firefox ESR** (open source), préconfiguré pour **ne collecter aucune donnée personnelle** et équipé d'un **Tor intégré activable en un clic**.

> Projet de type "profil durci + build reproductible" : on ne fork pas Firefox, on télécharge le binaire officiel Mozilla, puis on applique une configuration privacy stricte, un branding minimal, une page d'accueil intégrée et un routage Tor optionnel.

Le livrable final est **un seul fichier** : `dist/robotbotweb.exe`. Tu peux le mettre en ligne, le télécharger et le lancer : il extrait son moteur dans `%LOCALAPPDATA%`, garde ton profil au même endroit et démarre sans installation Windows.

## Télécharger / publier

Le livrable prêt à distribuer est `dist/robotbotweb.exe` (Windows 10/11 64 bits). La page publique de téléchargement est dans `docs/` : statique, sans ressource externe, prête pour **GitHub Pages**. Le guide complet — Release GitHub, lien direct, Pages, vérification SHA-256, signature Windows — est dans **[PUBLISH.md](PUBLISH.md)**.

```powershell
# Configure la page pour ton compte GitHub et la version courante
powershell -ExecutionPolicy Bypass -File .\docs\personalize.ps1 -User robotbotweb
```

Une fois publié, les liens ressemblent à :

- page : `https://robotbotweb.github.io/robotbotweb/`
- fichier : `https://github.com/robotbotweb/robotbotweb/releases/latest/download/robotbotweb.exe`

| Fichier | Rôle |
|---|---|
| `docs/index.html` | Page publique de téléchargement (statique, sans ressource externe). |
| `docs/presse/index.html` | Kit presse public : pitch, chiffres clés, captures, logo, liens officiels. |
| `docs/sitemap.xml` | Plan du site pour Google Search Console et Bing Webmaster. |
| `docs/robots.txt` | Autorise l'indexation et pointe vers le sitemap. |
| `docs/release.js` | Version, taille, SHA-256 et compte GitHub utilisés par la page. |
| `docs/personalize.ps1` | Met à jour la page pour un compte et une version. |
| `docs/assets/start.png` | Capture réelle de la page d'accueil. |
| `docs/assets/og.png` | Bannière Open Graph 1200×630. |
| `tools/capture-start.ps1` | Régénère les deux captures depuis le Firefox du build. |
| `PUBLISH.md` | Procédure de publication GitHub Releases + Pages. |


## Principes

- **Aucune télémétrie** : télémétrie, études, rapports de crash, Pocket, comptes Firefox désactivés par policy.
- **Aucune mise à jour automatique** : pas de connexions de mise à jour en arrière-plan (tu contrôles quand mettre à jour en relançant le build).
- **Pas de données personnelles par défaut** : suggestions/search suggestions désactivées, historique/formulaires/cookies nettoyés à la fermeture, pas d'autofill.
- **Page d'accueil intégrée** : le start page robotbotweb s'affiche au démarrage **et à chaque nouvel onglet**, avec une barre d'adresse propre (`about:newtab`, jamais de chemin `file://`).
- **Recherche privée** : **DuckDuckGo est le seul moteur visible**. Google, Bing, eBay, Perplexity, Qwant et Wikipédia sont retirés par policy, et l'installation de moteurs supplémentaires est bloquée.
- **Tor intégré** : un grand bouton **TOR** dans la barre d'outils active/désactive un routage SOCKS5 via Tor (binaire officiel Tor Expert Bundle embarqué). Aucun compte, aucun serveur à payer, aucun réglage réseau manuel.
- **Base open source** : moteur Gecko/Firefox (MPL 2.0). Les scripts de ce repo sont sous licence MIT.
- **Autonome** : un seul `.exe` à distribuer ; le moteur et le profil sont extraits dans `%LOCALAPPDATA%\robotbotweb`.

## Ce que ce n'est pas

- Ce n'est **pas** un fork de Firefox : pas de recompilation du moteur.
- Ce n'est **pas** Tor Browser : le Tor intégré route le trafic via le réseau Tor, mais robotbotweb n'embarque pas les protections anti-fingerprinting de Tor Browser. Pour un anonymat maximal, utilise Tor Browser.
- **Tor n'est pas un VPN** : ton fournisseur d'accès voit que tu utilises Tor (pas les sites visités), et le nœud de sortie Tor voit le trafic non chiffré. Ne te connecte pas à des comptes personnels critiques avec Tor activé si tu n'en as pas besoin.
- Le durcissement peut casser certains sites (WebRTC, DRM, cookies tiers, etc.). Ajuste `config/user.js` et `config/policies.json` selon tes besoins.

## Prérequis

- Windows 10/11 x64 (Windows 10 version 1803 ou plus récent pour construire : `tar.exe` est utilisé pour extraire le bundle Tor)
- PowerShell 5.1+ ou PowerShell 7+
- Connexion internet pour télécharger Firefox ESR et le bundle Tor lors du build

## Build

```powershell
# Depuis la racine du repo
powershell -ExecutionPolicy Bypass -File .\build.ps1
```

Options utiles :

```powershell
# Version ESR spécifique (par défaut: "latest", résolu depuis Mozilla)
powershell -ExecutionPolicy Bypass -File .\build.ps1 -FirefoxVersion "153.8.0esr"

# Langue
powershell -ExecutionPolicy Bypass -File .\build.ps1 -Locale "fr"

# Forcer le re-téléchargement
powershell -ExecutionPolicy Bypass -File .\build.ps1 -ForceDownload

# Utiliser un MSI déjà téléchargé (build hors ligne)
powershell -ExecutionPolicy Bypass -File .\build.ps1 -LocalArchive "C:\chemin\Firefox Setup 153.8.0esr.msi" -SkipChecksum
```

Le script télécharge le **MSI officiel** depuis `ftp.mozilla.org`, vérifie son **SHA-256** contre le fichier `SHA256SUMS` de Mozilla, puis extrait son contenu avec `tools/7zr.exe` (7-Zip console, domaine public). Rien n'est installé dans Windows : pas de registre, pas de `Program Files`.

Il télécharge aussi le **Tor Expert Bundle officiel** (`dist.torproject.org`), vérifie son **SHA-256** (version et empreinte épinglées dans `build.ps1`), puis copie `tor.exe` et les fichiers GeoIP dans `firefox/tor/`.

Enfin, il télécharge **rcedit** (outil open source de modification des ressources PE), vérifie son **SHA-256**, puis remplace l'icône et les libellés de `firefox.exe` pour que la barre des tâches, Alt-Tab et le gestionnaire de tâches affichent **robotbotweb** au lieu de Firefox.

Le build crée :

```
build/
  robotbotweb/
    firefox/              # Firefox ESR officiel, extrait sans installation
      tor/                # tor.exe + geoip (Tor Expert Bundle vérifié)
      robotbotweb.cfg     # AutoConfig : bouton Tor, proxy, nettoyage
      defaults/pref/autoconfig.js
    profile/              # Profil de développement (user.js + données de test)
    firefox/distribution/ # policies.json + distribution.ini
    robotbotweb.exe       # Lanceur de développement (nécessite le dossier firefox/)
    robotbotweb.lnk       # Raccourci Windows de développement
    launch.cmd            # Lanceur de secours
    VERSION               # Versions + hashes Firefox et Tor
robotbotweb.exe           # Copie du lanceur de développement à la racine
```

`build/robotbotweb/robotbotweb.exe` sert au développement : il démarre le moteur présent dans `build/robotbotweb/firefox` avec le profil `build/robotbotweb/profile`. **Ce n'est pas le livrable à publier.**

## Livrable unique (distribution)

```powershell
# Build complet + packaging en une commande
powershell -ExecutionPolicy Bypass -File .\build.ps1 -Package

# Ou packager un build existant
powershell -ExecutionPolicy Bypass -File .\package.ps1
```

`package.ps1` compresse le moteur Firefox et le template de profil dans un ZIP, puis compile `tools/Packer.cs` avec ce ZIP en ressource embarquée. Résultat :

```
dist/
  robotbotweb.exe          # Livrable unique (~139 Mo, icône robotbotweb intégrée)
  robotbotweb.exe.sha256   # Somme SHA-256 pour publication
```

Au premier lancement, `robotbotweb.exe` :

1. affiche une petite fenêtre de progression ;
2. extrait le moteur dans `%LOCALAPPDATA%\robotbotweb\app\<hash-du-payload>\` ;
3. crée le profil persistant dans `%LOCALAPPDATA%\robotbotweb\profile` ;
4. réapplique `user.js` à chaque démarrage ;
5. lance Firefox avec ce profil et désactive le crash reporter.

Les mises à jour utilisent un dossier `app\<hash>` différent : les anciens fichiers ne sont jamais réutilisés, et le profil est conservé. Les anciens dossiers `app\<hash>` complets sont supprimés automatiquement au lancement suivant (sauf si un Firefox tourne déjà).

> Le fichier fait environ **139 Mo** : trop volumineux pour un dépôt GitHub classique (limite de 100 Mo par fichier). Publie-le via **GitHub Releases**, Git LFS, ou un hébergeur de fichiers classique.

## Tor intégré

Un **grand bouton pilule `TOR`** est ajouté à droite de la barre d'adresse : icône oignon 24 px, libellé d'état en grand et pastille colorée. Le texte indique clairement **`TOR ACTIF`** ou **`TOR INACTIF`** : l'état ne dépend pas de la seule couleur. Il fonctionne sans compte, sans serveur à louer, sans configuration.

- **`TOR INACTIF`, violet sombre, pastille grise** : Tor est désactivé. Le navigateur utilise ta connexion normale.
- **`TOR …`, orange ambré, pastille jaune pulsante** : connexion à Tor en cours (« Bootstrapped … »).
- **`TOR ACTIF`, dégradé violet/rose avec halo lumineux, pastille verte pulsante** : Tor est actif. Tout le trafic HTTP/HTTPS passe par le réseau Tor.
- **`TOR …`, gris, pastille grise** : Tor est en cours de désactivation.

Au **premier lancement**, une barre de notification demande si Tor doit s'activer automatiquement à chaque démarrage : **Toujours activer Tor** ou **Non, rester hors Tor**. La réponse est mémorisée (`robotbotweb.tor.choiceDone`) et le bouton TOR permet de changer d'état à tout moment ; le dernier choix est conservé pour les lancements suivants.

Ce qui se passe quand tu actives le bouton :

1. `robotbotweb.cfg` écrit un `torrc` minimal et lance `tor.exe` en arrière-plan.
2. Le proxy Firefox est configuré en **SOCKS5** sur `127.0.0.1:9150`, avec `socks_remote_dns=true` (les DNS passent aussi par Tor).
3. Les prefetch, prédiction réseau, DoH (TRR), WebRTC et connexions spéculatives sont désactivés pendant l'activation pour éviter les fuites.
4. Tor construit un circuit ; le bouton passe au dégradé violet/rose avec halo à `Bootstrapped 100%`.
5. Quand tu désactives (ou fermes le navigateur), `tor.exe` est arrêté et **toutes les préférences proxy d'origine sont restaurées**.

Le torrc généré est conservé dans le dossier de données Tor (voir ci-dessous) pour diagnostic :

```
SocksPort 127.0.0.1:9150
SocksPolicy accept 127.0.0.1
SocksPolicy reject *
DataDirectory "<dossier de données Tor>"
Log notice file <dossier de données Tor>/tor.log
AvoidDiskWrites 1
ClientOnly 1
SafeLogging 1
```

### Où vont les données Tor ?

Le profil étant parfois sous un chemin contenant des caractères non ASCII (ex. `C:\Users\Mickaël\…`), robotbotweb utilise pour Tor un chemin **Windows 8.3** (`C:\Users\MICKAL~1\…`). Si les noms courts 8.3 sont désactivés, il bascule sur un dossier ASCII :

- `C:\ProgramData\robotbotweb\<hash>\tor-data\` (prioritaire)
- `C:\Users\Public\robotbotweb\<hash>\tor-data\` (repli)

Le hash est dérivé du chemin du profil. Après désactivation, tu peux supprimer ce dossier sans risque (Tor régénérera ses clés et son cache).

### Limites à connaître

- **Tor n'est pas un VPN.** Ton FAI voit que tu utilises Tor, et le nœud de sortie voit le trafic en clair. Le chiffrement HTTPS reste indispensable.
- **Pas de protection anti-fingerprinting Tor Browser.** Pour un anonymat fort, utilise Tor Browser.
- **Sites onion** : `.onion` fonctionne tant que Tor est actif (résolution via SOCKS).
- **Vitesse** : Tor est plus lent qu'une connexion directe ; c'est normal.
- **Premier démarrage** : la connexion peut prendre de quelques secondes à une minute selon le réseau.
- **Port 9150 occupé** : si un autre Tor tourne déjà, l'activation échoue avec un message explicite ; ferme l'autre programme.

### Vérifier que Tor fonctionne

Avec Tor activé, ouvre `https://check.torproject.org/` : la page doit confirmer « Congratulations. This browser is configured to use Tor. »

Tu peux aussi vérifier en ligne de commande :

```powershell
curl.exe --socks5-hostname 127.0.0.1:9150 https://check.torproject.org/api/ip
# {"IsTor":true,"IP":"…"}
```

## Lancer

### Version distribuée

Double-clique sur **`dist/robotbotweb.exe`**. Aucun dossier `build/` n'est nécessaire : tout est dans l'exécutable.

En ligne de commande :

```powershell
.\dist\robotbotweb.exe
```

### Développement

Double-clique sur **`robotbotweb.exe`** (à la racine du dépôt), sur `build/robotbotweb/robotbotweb.exe`, ou sur `robotbotweb.lnk`.

Lanceur de secours (si l'exécutable est bloqué) :

```powershell
.\build\robotbotweb\launch.cmd
```

Alternative en PowerShell (compile le build si nécessaire) : `.\launch.ps1`.

## Configuration privacy

Les réglages sont appliqués à deux niveaux :

| Fichier | Rôle |
|---|---|
| `config/policies.json` | Policies entreprise Firefox (télémétrie, updates, Pocket, études, etc.). Copié dans `firefox/distribution/policies.json`. |
| `config/user.js` | Préférences durcies au niveau profil. Copié dans `profile/user.js`. |
| `config/distribution.ini` | Identifiant de distribution lu par Firefox (`id=robotbotweb`). |
| `config/about-newtab.html` | Page de démarrage / nouvel onglet, injectée dans le Firefox embarqué. |
| `config/autoconfig.js` | Active AutoConfig dans Firefox (`general.config.filename`, sandbox désactivé). |
| `config/robotbotweb.cfg` | AutoConfig privilégié : bouton Tor, lancement/arrêt de `tor.exe`, prefs proxy, nettoyage à la fermeture. |
| `tools/Launcher.cs` | Source du lanceur de développement. |
| `tools/Packer.cs` | Source du livrable unique auto-extractible. |
| `tools/make-logo.ps1` | Génère le logo et les icônes dans `assets/`. |

Modifie ces fichiers puis relance `build.ps1` (les fichiers de config sont réappliqués à chaque build).

## Personnalisation (nom, logo, accueil)

- **Nom et logo dans Firefox** : `build.ps1` remplace les chaînes de marque et les images dans `firefox/browser/omni.ja` (`brand.properties`, `brand.ftl`, icônes, logo de la fenêtre À propos).
- **Icône de l'application et de la barre des tâches** : `assets/robotbotweb.ico` est intégrée dans `robotbotweb.exe` à la compilation, puis posée sur `firefox.exe` avec **rcedit**. La fenêtre Firefox, Alt-Tab et le gestionnaire de tâches affichent donc l'écusson robotbotweb, pas le logo Firefox. Cette modification change les ressources du binaire Mozilla et **invalide sa signature Authenticode d'origine** (voir la section Sécurité).
- **Page d'accueil / nouvel onglet** : `config/about-newtab.html` remplace les ressources HTML du New Tab intégré de Firefox (`chrome/browser/builtin-addons/newtab/prerendered/`). La barre d'adresse affiche donc `about:newtab`, pas un chemin local. La page est offline, sans requête externe, avec une direction artistique sombre, des animations d'entrée, une aurora lente, un halo rotatif, un spotlight qui suit le pointeur, des tuiles à balayage lumineux et un titre à dégradé animé. Elle respecte `prefers-reduced-motion`. La barre de recherche de la page et la barre d'adresse utilisent **DuckDuckGo**, seul moteur conservé par la policy `SearchEngines`.
- **Regénérer le logo** :

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\make-logo.ps1
```

Puis relance `build.ps1` pour réappliquer le branding.

> Le rebranding est prévu pour un usage local/personnel. Firefox et ses logos sont des marques de la Fondation Mozilla ; ne redistribue pas cette application en la présentant comme un produit Mozilla officiel.

## Vérifier

Dans robotbotweb, ouvre :

- `about:newtab` — la page robotbotweb doit s'afficher, y compris dans un nouvel onglet (Ctrl+T).
- Le bouton **Tor** doit être visible à droite de la barre d'adresse ; clique dessus et vérifie `https://check.torproject.org/`.
- `about:policies` — confirme que les policies sont actives.
- `about:telemetry` — doit indiquer que la télémétrie est désactivée.
- `about:config` — vérifie les prefs clés (`datareporting.policy.dataSubmissionEnabled`, etc.).
- `about:profiles` — confirme que le profil utilisé est `%LOCALAPPDATA%\robotbotweb\profile` (version distribuée).

## Mise à jour

robotbotweb ne se met pas à jour tout seul par design. Pour mettre à jour :

1. Passe `-FirefoxVersion "153.x.xesr"` (ou `-ForceDownload` pour reprendre la dernière version ESR).
2. Pour Tor, mets à jour `$TorVersion` / `$TorBundleSha256` dans `build.ps1` avec les valeurs du bundle officiel.
3. Relance `build.ps1 -Package`.
4. Publie le nouveau `dist/robotbotweb.exe` (garde `robotbotweb.exe.sha256` à côté).
5. Vérifie `about:policies` et le bouton Tor après lancement.

Le profil `%LOCALAPPDATA%\robotbotweb\profile` est conservé : tes marque-pages et réglages de session ne sont pas écrasés, seul `user.js` est remis à jour. Les anciens dossiers de payload sont supprimés au lancement suivant. Côté développement, le dossier `build/robotbotweb/profile` est également conservé.

## Sécurité / limites

- **Pas de sandboxing custom** : on utilise la sandbox Firefox standard. AutoConfig tourne avec les privilèges système uniquement parce que `general.config.sandbox_enabled=false` est requis pour piloter Tor ; ne modifie pas `robotbotweb.cfg` après distribution.
- **Pas de mises à jour auto** = tu dois mettre à jour manuellement pour recevoir les correctifs de sécurité (Firefox **et** Tor).
- **Exécutable non signé** : `robotbotweb.exe` est compilé localement, Windows SmartScreen peut afficher un avertissement au premier lancement. Pour une publication large, signe le binaire avec un certificat de signature de code.
- **Signature Firefox modifiée** : pour afficher l'icône robotbotweb dans la barre des tâches, `build.ps1` modifie les ressources de `firefox.exe` avec rcedit. Le binaire n'est alors plus couvert par la signature Authenticode de Mozilla. Le moteur reste le Firefox ESR officiel (empreinte MSI vérifiée), mais si ton modèle de menace exige une chaîne de signature Mozilla intacte, retire l'appel à `Set-FirefoxIcon` dans `build.ps1` et accepte l'icône Firefox d'origine.
- **Antivirus et binaire Tor** : `tor.exe` (binaire officiel Tor Project) peut déclencher des heuristiques antivirus lors du premier lancement, comme tout Tor bundlé. Vérifie la signature/empreinte du bundle et ajoute une exclusion si nécessaire.
- **Auto-extraction** : certains antivirus peuvent analyser plus lentement le premier lancement (gros exécutable auto-extractible). Le contenu extrait provient uniquement du build officiel Firefox + Tor Expert Bundle + de ce dépôt.
- **Branding réappliqué au build** : une mise à jour de Firefox écrase `omni.ja` ; relance simplement `build.ps1 -Package` pour réappliquer nom, logo et page d'accueil.
- **Fingerprinting** : la config réduit certaines fuites, mais n'égale pas Tor Browser. Active `privacy.resistFingerprinting` dans `config/user.js` si tu acceptes les compromis d'ergonomie.
- **Tor n'anonymise pas les erreurs d'usage** : ne te connecte pas à des comptes nominatifs si tu cherches l'anonymat, et garde HTTPS. Tor protège le transport, pas le contenu que tu publies.
- **Extensions** : installe uniquement des extensions auditées; elles peuvent voir/collecter des données.

## Licence

- Scripts et configuration de ce repo : [MIT](./LICENSE).
- Firefox est un logiciel Mozilla sous [MPL 2.0](https://www.mozilla.org/en-US/MPL/2.0/).
- Firefox et les logos Firefox sont des marques déposées de la Fondation Mozilla.
- robotbotweb n'est pas affilié à Mozilla et n'est pas un produit Mozilla officiel.
