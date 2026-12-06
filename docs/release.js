// Configuration publique de la page de téléchargement.
// Ce fichier est chargé par index.html : aucune ressource externe, aucun appel réseau.
//
// Après chaque nouvelle version :
//   1. relance build.ps1 puis package.ps1
//   2. lance docs/personalize.ps1 (il met à jour version, taille, SHA-256 et date)
//   3. publie une nouvelle Release GitHub avec le même nom d'asset : robotbotweb.exe
window.RB_RELEASE = {
  user: "menaheslouis006-crypto",
  repo: "robotbotweb",
  version: "1.0.0",
  size: "139 Mo",
  sha256: "8cafac14bfa94444abab4cceeab39444c0a334390755bccc9e0527d40f6e0fe0",
  date: "6 décembre 2026"
};
