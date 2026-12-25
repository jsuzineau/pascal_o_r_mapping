#!/bin/bash
# Crée instances/<nom>/.env avec des mots de passe aléatoires. Ne démarre rien.
# Usage : 00_instance_nouvelle.sh <nom> <port_wordpress> <port_phpmyadmin> <url> [serveur]
# Avec "serveur" : écoute sur 127.0.0.1 seulement, sans phpMyAdmin.
set -e
cd "$(dirname "$0")"
if [ $# -lt 4 ] || [ $# -gt 5 ] || [ "${5:-serveur}" != serveur ]
then
    echo "Usage : $(basename "$0") <nom> <port_wordpress> <port_phpmyadmin> <url> [serveur]" >&2
    echo "Ex.   : $(basename "$0") Mon_Client 8090 8091 http://192.168.1.10:8090" >&2
    exit 1
fi
NOM="$1"; PORT_WP="$2"; PORT_PMA="$3"; URL="${4%/}"
if [ "${5:-}" = serveur ]
then
    BIND_IP=127.0.0.1; PROFILS=
else
    BIND_IP=; PROFILS=pma
fi
if [[ ! "$NOM" =~ ^[A-Za-z0-9][A-Za-z0-9_-]*$ ]]
then
    echo "Nom invalide : lettres sans accent, chiffres, - et _ seulement" >&2; exit 1
fi
if [ -e "instances/$NOM" ]; then echo "instances/$NOM existe déjà" >&2; exit 1; fi

# Docker Compose impose des minuscules
PROJET="${NOM,,}"
# Échoue ici si Docker est inaccessible (sudo oublié)
VOLUMES="$(docker volume ls -q --filter "label=com.docker.compose.project=$PROJET")"
if grep -qsx "COMPOSE_PROJECT_NAME=$PROJET" instances/*/.env \
   || [ -n "$VOLUMES" ]
then
    echo "Le projet Docker $PROJET existe déjà" >&2; exit 1
fi
for p in "$PORT_WP" "$PORT_PMA"
do
    if grep -qsE "^(WORDPRESS|PHPMYADMIN)_PORT=$p\$" instances/*/.env
    then
        echo "Le port $p est déjà pris par une autre instance" >&2; exit 1
    fi
done

aleatoire() { openssl rand -hex 16; }
umask 077
mkdir -p "instances/$NOM"
cat > "instances/$NOM/.env" <<EOF
COMPOSE_PROJECT_NAME=$PROJET
MARIADB_DATABASE=wordpress
MARIADB_USER=wordpress
MARIADB_PASSWORD=$(aleatoire)
MARIADB_ROOT_PASSWORD=$(aleatoire)
WP_HOME=$URL
WP_SITEURL=$URL
WP_ENVIRONMENT_TYPE=production
WORDPRESS_PORT=$PORT_WP
PHPMYADMIN_PORT=$PORT_PMA
BIND_IP=$BIND_IP
COMPOSE_PROFILES=$PROFILS
WP_TITLE=${NOM//_/ }
WP_ADMIN_USER=admin
WP_ADMIN_PASSWORD=$(aleatoire)
WP_ADMIN_EMAIL=test@example.local
EOF
if [ -n "${SUDO_USER:-}" ]; then chown "$SUDO_USER:" instances "instances/$NOM" "instances/$NOM/.env"; fi
echo "Créé : instances/$NOM/.env (projet Docker : $PROJET)"
