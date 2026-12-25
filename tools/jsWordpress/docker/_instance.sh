# Chargé par les autres scripts : source "$(dirname "$0")/_instance.sh"
# Sélectionne l'instance donnée en 1er paramètre et définit dc() et valeur().
set -e
cd "$(dirname "${BASH_SOURCE[0]}")"

INSTANCE="${1:-}"
DOSSIER="instances/$INSTANCE"
if [ -z "$INSTANCE" ] || [ ! -f "$DOSSIER/.env" ]
then
    echo "Usage : $(basename "$0") <instance>" >&2
    echo "Instances disponibles :" >&2
    for f in instances/*/.env
    do
        if [ -f "$f" ]; then echo "  $(basename "$(dirname "$f")")" >&2; fi
    done
    exit 1
fi

# Les variables du shell primeraient sur le .env de l'instance
unset COMPOSE_PROJECT_NAME COMPOSE_FILE COMPOSE_PROFILES COMPOSE_ENV_FILES

dc() { docker compose --env-file "$DOSSIER/.env" "$@"; }

# Lit une variable du .env de l'instance
valeur()
{
    local v
    v="$(sed -n "s/^$1=//p" "$DOSSIER/.env" | tail -n 1)"
    if [ -z "$v" ]; then echo "$1 manquant dans $DOSSIER/.env" >&2; return 1; fi
    printf '%s\n' "$v"
}
