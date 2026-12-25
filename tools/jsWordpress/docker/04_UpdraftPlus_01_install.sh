#!/bin/bash
source "$(dirname "$0")/_instance.sh"

dc exec wpcli wp plugin install updraftplus --activate --allow-root
