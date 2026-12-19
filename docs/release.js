// Configuration publique de la page de téléchargement.
// Ce fichier est chargé par index.html : aucune ressource externe, aucun appel réseau.
//
// Après chaque nouvelle version :
//   1. relance build.ps1 puis package.ps1
//   2. lance docs/personalize.ps1 (il met à jour version, taille, SHA-256 et date)
//   3. publie une nouvelle Release GitHub avec le même nom d'asset : robotbotweb.exe
window.RB_RELEASE = {
  user: "robotbotweb",
  repo: "robotbotweb",
  version: "1.0.1",
  size: "139 Mo",
  sha256: "fac0b342cde5b5ef8c1763460d8abf1e2c304b2deb7e5eda54e2c021594350ce",
  date: "6 décembre 2026",
  androidVersion: "1.0.4",
  androidSize: "228.0 Mo",
  androidSha256: "461f7546c9c0fc739d3a843a8d9272e466954a6e024f27d1d78fe81e672b4c73",
  androidDate: "19 décembre 2026"
};
