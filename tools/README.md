# tools/

Outils utilises par le build et le packaging. Les scripts sont en PowerShell 5.1
et le code C# cible .NET Framework 4.x (compilé avec `csc.exe` fourni par Windows).

## `7zr.exe`

`7zr.exe` est la version console autonome de **7-Zip**, utilisée uniquement pour
extraire le paquet d'installation Firefox (MSI/EXE auto-extractible) sans
installer Firefox dans Windows.

- Source : https://www.7-zip.org/a/7zr.exe
- Version : 7-Zip 26.04 (x86), 2026-10-05
- Licence : domaine public (Igor Pavlov)
- SHA-256 : `256feca8e274e5da655e2a284fabafd9f554365eb164862089dacd4e8276d282`

`build.ps1` vérifie cette empreinte avant chaque utilisation. Si le fichier est
remplacé, mets à jour la constante `$SevenZipSha256` dans `build.ps1`.

## `Launcher.cs`

Lanceur de développement. Il démarre `build/robotbotweb/firefox/firefox.exe`
avec le profil `build/robotbotweb/profile`. Il est compilé par `build.ps1` en
`build/robotbotweb/robotbotweb.exe` (et copié à la racine du dépôt).

Ce lanceur dépend du dossier `build/` : ce n'est pas le livrable de distribution.

## `Packer.cs`

Lanceur auto-extractible du livrable unique. Il embarque le moteur Firefox et le
template de profil dans un ZIP, extrait le tout dans
`%LOCALAPPDATA%\robotbotweb\app\<hash>\` au premier lancement, crée le profil
persistant dans `%LOCALAPPDATA%\robotbotweb\profile`, puis démarre Firefox.

Au lancement, il supprime aussi les anciens dossiers `app\<hash>` complets
laissés par une version précédente (sauf si un processus Firefox tourne déjà),
pour éviter l'accumulation de plusieurs centaines de Mo à chaque mise à jour.

Compilé par `package.ps1` avec :

```powershell
csc /target:winexe /resource:payload.zip,robotbotweb.payload ...
```

## Tor Expert Bundle

Le binaire Tor n'est pas stocké dans le dépôt. `build.ps1` télécharge
`tor-expert-bundle-windows-x86_64-<version>.tar.gz` depuis
`https://dist.torproject.org/torbrowser/`, vérifie son SHA-256 (constantes
`$TorVersion` / `$TorBundleSha256` dans `build.ps1`), puis copie `tor/tor.exe`,
`data/geoip` et `data/geoip6` dans `firefox/tor/`.

L'extraction utilise `%WINDIR%\System32\tar.exe` (Windows 10 1803+) car
`7zr.exe` ne gère pas `.tar.gz`. Le bundle est mis en cache dans
`.cache/tor-expert-bundle-windows-x86_64-<version>.tar.gz`.

Le fichier `firefox/robotbotweb.cfg` (AutoConfig) lance et arrête `tor.exe` et
pilote les préférences proxy ; il est copié par `build.ps1` en même temps que
`defaults/pref/autoconfig.js`. Il construit aussi le grand bouton pilule `TOR`
(icône oignon 24 px, libellé en gras, pastille et halo par état).

La policy `SearchEngines` de `config/policies.json` force **DuckDuckGo** comme
moteur par défaut et retire les autres moteurs visibles (Google, Bing, eBay,
Perplexity, Qwant, Wikipédia).

## `make-logo.ps1`

Génère le logo écusson et toutes les icônes de branding dans `assets/` (PNG, ICO,
SVG), y compris `robotbotweb.ico` utilisé par le lanceur et par la ressource
d'icône de `firefox.exe`. Relance ensuite `build.ps1` pour réappliquer les
images dans `omni.ja` et reposer l'icône sur le moteur.

## rcedit (téléchargé au build)

`build.ps1` télécharge `rcedit-x64.exe` depuis les releases GitHub d'Electron,
vérifie son SHA-256, puis remplace l'icône et les libellés `FileDescription` /
`ProductName` de `firefox.exe`. Résultat : la barre des tâches, Alt-Tab et le
gestionnaire de tâches affichent **robotbotweb**.

Le binaire est mis en cache dans `.cache/rcedit-x64.exe` et n'est pas stocké dans
le dépôt. Cette opération modifie les ressources d'un binaire signé par Mozilla :
la signature Authenticode d'origine n'est plus valide. Le MSI Firefox, lui, est
toujours vérifié avant extraction.

## `capture-start.ps1`

Lance le Firefox du build en headless avec Marionette, ouvre `about:newtab`, fige
les animations et écrit les images de la page de téléchargement :

- `docs/assets/start.png` — capture 1366×683 de la vraie page d'accueil ;
- `docs/assets/og.png` — bannière 1200×630 pour Open Graph / réseaux sociaux.

À relancer après une modification visible de `config/about-newtab.html`, puis
republier `docs/` sur GitHub Pages. Nécessite `build/robotbotweb/firefox/firefox.exe`.
