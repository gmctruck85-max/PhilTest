# PhilTest pour iPhone

Petite app qui affiche la page du boîtier PhilTest en plein écran (pas de barre Safari).

- Adresse par défaut : `https://192.168.4.1/` (iPhone sur le Wi-Fi « PhilTest »).
- Appui long à deux doigts (1 s) : changer l'adresse (ex. simulateur `https://IP-DU-PC:8443`).
- Tirer vers le bas : recharger. Écran toujours allumé tant que l'app est ouverte.
- Liens vers Internet : ouverts dans Safari.
- La page (data/ du boîtier) reconnaît l'app par « PhilTestApp/ » dans le user-agent : mêmes fichiers pour Safari et l'app.
- Le certificat du boîtier est accepté sur le réseau local, sans installer le profil.
- GPS de l'enregistreur de randonnée, boîtes de confirmation, téléchargements CSV/GPX (feuille de partage).

Compilé par GitHub Actions (`.github/workflows/build.yml`), sans signature ; installé avec iloader.
