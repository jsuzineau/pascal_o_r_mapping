#!/bin/bash
source "$(dirname "$0")/_instance.sh"

URL="$(valeur WP_HOME)"
TITRE="$(valeur WP_TITLE)"
ADMIN="$(valeur WP_ADMIN_USER)"
MOT_DE_PASSE="$(valeur WP_ADMIN_PASSWORD)"
EMAIL="$(valeur WP_ADMIN_EMAIL)"
dc exec wpcli wp core install \
  --url="$URL" \
  --title="$TITRE" \
  --admin_user="$ADMIN" \
  --admin_password="$MOT_DE_PASSE" \
  --admin_email="$EMAIL" \
  --skip-email \
  --allow-root
