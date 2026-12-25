#!/bin/bash
source "$(dirname "$0")/_instance.sh"

jq . "$DOSSIER/wordpress-openapi.json" > "$DOSSIER/wordpress-openapi_jq.json"
