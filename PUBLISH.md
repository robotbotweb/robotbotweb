# Publier robotbotweb

Objectif : obtenir une page publique avec un bouton de téléchargement, un lien stable,
et un fichier que n'importe qui peut récupérer sans compte GitHub.

La stratégie recommandée tient en deux briques gratuites :

| Brique | Rôle | Limite utile |
|---|---|---|
| **GitHub Releases** | Héberge le `.exe` et son empreinte | 2 Go par fichier |
| **GitHub Pages** | Sert la page `docs/` en HTTPS | 1 Go par site |

> GitHub limite les fichiers d'un dépôt à **100 Mo**. Le `.exe` fait ~139 Mo :
> il doit donc passer par une **Release**, pas par un simple commit. C'est normal,
> c'est exactement le cas d'usage des Releases.

---

## 0. Pré-requis

- Un compte **github.com** gratuit.
- Le dépôt doit être **public** (GitHub Pages gratuit ne fonctionne pas sur un dépôt privé).
- Aucun outil à installer : tout se fait dans le navigateur. `git` n'est pas nécessaire.

---

## 1. Configurer la page

À la racine du projet :

```powershell
powershell -ExecutionPolicy Bypass -File .\docs\personalize.ps1 -User menaheslouis006-crypto
```

Le script :

- vérifie le nom d'utilisateur GitHub ;
- lit la version, la taille et le **SHA-256** de `dist\robotbotweb.exe` ;
- met à jour `docs/release.js` et les liens absolus de `docs/index.html`
  (GitHub, GitHub Pages, `og:url`, `og:image`) ;
- affiche l'URL finale du site.

Options utiles :

```powershell
# Forcer une version ou une empreinte (si dist/ n'est pas présent)
powershell -ExecutionPolicy Bypass -File .\docs\personalize.ps1 -User monpseudo -Version 1.0.1 -Sha256 "..."

# Forcer la date affichée
powershell -ExecutionPolicy Bypass -File .\docs\personalize.ps1 -User monpseudo -Date "12 janvier 2027"
```

Tant que `menaheslouis006-crypto` est présent, la page affiche un avertissement et les boutons
renvoient vers cet avertissement : impossible de partager un lien cassé par erreur.

---

## 2. Créer le dépôt

1. Va sur **github.com** → **New repository**.
2. Nom : `robotbotweb`.
3. Visibilité : **Public**.
4. Coche éventuellement **Add a README file**, puis **Create repository**.

Le dépôt peut rester vide : la Release et la page suffisent. Si tu veux publier
le code, ajoute ensuite les fichiers du projet (sans `build/`, `dist/` ni `.cache/`).

---

## 3. Publier la Release

1. Dans le dépôt : **Releases** (colonne de droite) → **Draft a new release**.
2. **Choose a tag** → tape `v1.0.0` → **Create new tag on publish**.
3. Titre : `robotbotweb 1.0.0`.
4. Description : ce qui change, la config requise, un rappel SmartScreen.
5. Dans **Attach binaries**, glisse-dépose :
   - `dist\robotbotweb.exe`
   - `dist\robotbotweb.exe.sha256`
6. **Publish release**.

Le lien direct devient :

```
https://github.com/menaheslouis006-crypto/robotbotweb/releases/latest/download/robotbotweb.exe
```

Ce lien pointe **toujours vers la dernière Release**. Il faut donc :

- garder exactement le nom d'asset `robotbotweb.exe` à chaque version ;
- publier la nouvelle Release avant de communiquer dessus.

L'empreinte est disponible au même endroit :

```
https://github.com/menaheslouis006-crypto/robotbotweb/releases/latest/download/robotbotweb.exe.sha256
```

---

## 4. Mettre la page en ligne (GitHub Pages)

### Via l'interface web (recommandé si tu n'as pas git)

1. Dans le dépôt : **Add file** → **Upload files**.
2. Glisse le dossier `docs` complet (ou ses fichiers en conservant l'arborescence) :
   ```
   docs/index.html
   docs/release.js
   docs/personalize.ps1   (facultatif, mais utile)
   docs/assets/start.png
   docs/assets/og.png
   ```
3. Commit sur la branche `main`.
4. **Settings** → **Pages**.
5. **Source** : *Deploy from a branch*.
6. **Branch** : `main` — **Folder** : `/docs`.
7. **Save**, puis attends 1 à 2 minutes.

L'adresse publique est :

```
https://menaheslouis006-crypto.github.io/robotbotweb/
```

### Via git (optionnel)

```powershell
git init
git add docs README.md PUBLISH.md LICENSE
git commit -m "Page de telechargement robotbotweb"
git branch -M main
git remote add origin https://github.com/menaheslouis006-crypto/robotbotweb.git
git push -u origin main
```

Puis active Pages comme ci-dessus.

---

## 5. Vérifier avant de partager

- Ouvre la page **en navigation privée** (sans cache).
- Le bouton télécharge bien `robotbotweb.exe` et non une page 404.
- La version, la taille et le SHA-256 affichés correspondent à `dist\robotbotweb.exe`.
- Le bouton **Copier** copie l'empreinte complète.
- La page s'affiche correctement en mobile (largeur ~390 px).
- `https://menaheslouis006-crypto.github.io/robotbotweb/` est en **HTTPS**.

Test rapide de l'empreinte :

```powershell
certutil -hashfile .\robotbotweb.exe SHA256
```

La valeur doit être identique à celle de `dist\robotbotweb.exe.sha256` et à celle
affichée sur la page. Si elle diffère, le fichier a été altéré : ne le lance pas.

---

## 6. À chaque nouvelle version

1. Relance le build et le packaging :
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\build.ps1
   powershell -ExecutionPolicy Bypass -File .\package.ps1
   ```
2. Mets à jour la page :
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\docs\personalize.ps1 -User menaheslouis006-crypto -Version 1.0.1
   ```
3. Sur GitHub, remplace `docs/release.js` (et `docs/index.html` s'il a changé) :
   **Add file** → **Upload files**, ou édite `release.js` directement avec le crayon.
4. Crée une **nouvelle Release** avec le tag `v1.0.1` et le même nom d'asset
   `robotbotweb.exe`. Le lien `releases/latest/download/...` se met à jour tout seul.
5. Si la page d'accueil a changé, remplace aussi `docs/assets/start.png` et
   `docs/assets/og.png` (voir `tools/README.md`).

Aucun redéploiement manuel de Pages n'est nécessaire : un commit sur `main`
republie le site automatiquement.

---

## 7. L'avertissement Windows (SmartScreen)

Le binaire n'est pas signé. Au premier lancement, Windows peut afficher :

> Windows a protégé votre PC

C'est un avertissement de **réputation**, pas un antivirus qui aurait trouvé un virus.
La page explique déjà la marche à suivre :

1. **Informations complémentaires**
2. **Exécuter quand même**

Pour supprimer progressivement cet avertissement :

- **SignPath.io Foundation** signe gratuitement les projets open source
  (candidature, validation du projet, signature via CI).
- **Certificat OV** : identité vérifiée, ~250–500 €/an, token matériel obligatoire.
- **Certificat EV** : réputation immédiate, plus cher.
- **Azure Trusted Signing** : solution Microsoft à faible coût mensuel, mais
  réservée aux organisations avec un historique vérifiable.

Tant que le binaire n'est pas signé :

- publie toujours le SHA-256 ;
- ne demande jamais aux utilisateurs de désactiver SmartScreen ou l'antivirus ;
- explique l'avertissement sur la page (c'est déjà fait) ;
- évite les noms de fichiers qui ressemblent à des installateurs génériques.

---

## 8. Droits, marque et transparence

- Le moteur est **Firefox ESR**, sous **MPL 2.0**. Les fichiers de licence du moteur
  sont inclus dans le build ; ne les supprime pas.
- Les scripts et la configuration du projet sont sous **MIT** (`LICENSE`).
- **robotbotweb n'est pas affilié à Mozilla.** Le nom, l'icône et les libellés
  Mozilla/Firefox sont remplacés ; il faut le dire clairement (c'est le cas sur la
  page et dans le README).
- Le projet ne collecte rien : garde cette promesse vérifiable en publiant les
  scripts de build et de configuration.
- Pour un dépôt public, ajoute une **politique de confidentialité** courte si tu
  vises des annuaires ou des stores : profil local, aucune télémétrie, Tor optionnel,
  pas de compte.

---

## 9. Alternatives d'hébergement

| Option | Pour qui | À savoir |
|---|---|---|
| **GitHub Releases + Pages** | recommandé | gratuit, HTTPS, lien stable, 2 Go/fichier |
| **SourceForge** | projets qui veulent un miroir | interface lourde, page publique correcte |
| **Internet Archive** | archivage long terme | pas une page produit, mais un miroir fiable |
| **Cloudflare R2 + domaine** | site perso | carte bancaire requise, egress gratuit |
| **Google Drive / WeTransfer** | à éviter | quotas, expiration, avertissements « fichier dangereux » |

---

## 10. Checklist de publication

- [ ] `docs/personalize.ps1 -User ...` exécuté sans erreur
- [ ] dépôt public créé
- [ ] Release `v1.0.0` publiée avec `robotbotweb.exe` + `.sha256`
- [ ] GitHub Pages activé sur `main` / `/docs`
- [ ] page testée en navigation privée, en mobile, en HTTPS
- [ ] téléchargement testé sur une autre machine
- [ ] SHA-256 identique partout (page, fichier `.sha256`, binaire téléchargé)
- [ ] avertissement SmartScreen expliqué
- [ ] lien de la **page** partagé (pas le lien brut du fichier)

Le lien à communiquer est celui de la page :

```
https://menaheslouis006-crypto.github.io/robotbotweb/
```
