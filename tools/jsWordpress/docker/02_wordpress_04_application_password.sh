#!/bin/bash
source "$(dirname "$0")/_instance.sh"

dc exec wpcli wp user application-password create admin "import-pascal" --porcelain --allow-root > "$DOSSIER/application_password.txt"
