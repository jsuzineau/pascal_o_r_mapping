#!/bin/bash
# Liste les instances, leur projet Compose et leur adresse
cd "$(dirname "$0")"
for f in instances/*/.env
do
    [ -f "$f" ] || continue
    echo "$(basename "$(dirname "$f")") : projet $(sed -n 's/^COMPOSE_PROJECT_NAME=//p' "$f"), $(sed -n 's/^WP_HOME=//p' "$f")"
done
