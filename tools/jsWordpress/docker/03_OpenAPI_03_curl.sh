#!/bin/bash
source "$(dirname "$0")/_instance.sh"

URL="$(valeur WP_HOME)"
curl -f -H "Accept: application/json" "$URL/wp-json-openapi" -o "$DOSSIER/wordpress-openapi.json"
