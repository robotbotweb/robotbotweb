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
  androidVersion: "1.0",
  androidSize: "496.2 Mo",
  androidSha256: "b693fdb9d619e8e77775ca9d9afe1c25a59b6bdb0bd3aed50d0401b242069271",
  androidDate: "19 décembre 2026"
};
