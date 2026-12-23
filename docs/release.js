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
  androidVersion: "1.0.5",
  androidSize: "242.3 Mo",
  androidSha256: "96236b86e933e64cd8b39f27ee5db469043d1c87ce8c4bd8127bcc5151b904fd",
  androidDate: "23 décembre 2026"
};
