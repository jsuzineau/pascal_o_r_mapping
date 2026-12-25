#!/bin/bash
source "$(dirname "$0")/_instance.sh"

dc exec wpcli wp plugin install wp-openapi --activate --allow-root
