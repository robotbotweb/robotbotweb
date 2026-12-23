# robotbotweb sur Android — guide simple

## Installer

1. Télécharge `robotbotweb-mobile.apk` sur ton téléphone.
2. Ouvre le fichier. Android demande d'autoriser l'installation depuis une source inconnue :
   **Paramètres → Sécurité → Sources inconnues → Autoriser**.
3. Appuie sur **Installer**, puis **Ouvrir**.

Aucun compte, aucune inscription, aucune application supplémentaire.

## Première ouverture

Une question apparaît : **« Veux-tu activer Tor intégré au démarrage ? »**

- **Oui, activer Tor** : Tor démarre directement dans robotbotweb.
  Pas besoin d'Orbot, pas rien à installer d'autre.
- **Non, sans Tor** : l'appli s'ouvre directement avec la page d'accueil.

## Le bouton TOR

Le gros bouton affiche toujours son état :

- **TOR DÉMARRAGE…** (bleu) : Tor est en train de se connecter.
- **TOR ACTIF** (vert) : le trafic passe par le réseau Tor intégré.
- **TOR INACTIF** (rouge) : connexion directe.
- **TOR ERREUR · TOUCHER** : Tor n'a pas pu démarrer ; touche le bouton pour réessayer ou désactiver.

Appuie dessus pour changer. Le navigateur ne redémarre pas : Tor s'active ou se désactive tout de suite.
Le premier démarrage de Tor peut prendre quelques secondes (c'est normal).

## Recherche

Tape ce que tu cherches dans la barre et appuie sur **GO** :
la recherche passe **uniquement par DuckDuckGo**. Si tu cliques sur un lien Google, Bing ou Yahoo,
robotbotweb te renvoie vers DuckDuckGo.

## Pour aller plus loin

- Page du projet : https://robotbotweb.github.io/robotbotweb/
- Code source : https://github.com/robotbotweb/robotbotweb

robotbotweb n'est pas Tor Browser et n'est pas affilié à Mozilla ni au Tor Project.
