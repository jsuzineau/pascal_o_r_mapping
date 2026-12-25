# WordPress dans Docker, plusieurs instances

`docker-compose.yml` et les scripts sont communs. Chaque site a son dossier
`instances/<nom>/`, avec son `.env` : nom de projet Docker, ports, adresse, mots de passe.

Le dossier `instances/` est entièrement ignoré par git : ni les noms des sites ni leurs
mots de passe ne sont publiés. Ne pas y faire de `git add -f`. Attention,
`git clean -x` l'effacerait : en garder une sauvegarde.

## Créer un site

```bash
./00_instance_nouvelle.sh Mon_Client 8090 8091 http://192.168.1.10:8090
./01_compose_01_up.sh Mon_Client
./02_wordpress_01_install.sh Mon_Client
```

Au premier démarrage, MariaDB met quelques secondes à être prête. Si l'installation
échoue sur la connexion à la base, la relancer.

Tous les scripts `01_` à `04_` et `00_inspect.sh` prennent le nom de l'instance en
paramètre. Sans paramètre, ils affichent les instances disponibles.
`./00_instance_liste.sh` donne aussi leurs adresses.

## Sur un serveur public

Ajouter `serveur` à la fin de `00_instance_nouvelle.sh` : les ports n'écoutent que sur
`127.0.0.1` (à publier par un proxy https) et phpMyAdmin n'est pas démarré. Si Docker
demande `sudo`, lancer les scripts avec `sudo`.

phpMyAdmin s'active avec `COMPOSE_PROFILES=pma` dans le `.env` de l'instance. Il ouvre
la base en root sans mot de passe : à réserver à un réseau de confiance.

## Reprendre une installation antérieure (un seul `.env`)

1. Sauvegarder la base et les fichiers.
2. Relever le nom de projet avec `docker compose ls -a` (`docker` si le dossier s'appelle ainsi).
3. `mkdir -p instances/<nom> && mv .env instances/<nom>/.env`
4. Ajouter dans ce `.env` : `COMPOSE_PROJECT_NAME=<nom relevé>`, et `WP_HOME` et
   `WP_SITEURL` s'ils manquent, et `COMPOSE_PROFILES=pma` pour garder phpMyAdmin. Avec un autre nom de projet, le site démarrerait
   sur des volumes vides.
5. `./01_compose_01_up.sh <nom>` : les conteneurs sont recréés et renommés, les volumes conservés.

## FTP (optionnel)

Ajouter `COMPOSE_PROFILES=ftp` (ou `pma,ftp`) et `FTP_PASS=...` dans le `.env` de l'instance.
Ses ports sont fixes : une seule instance à la fois.
