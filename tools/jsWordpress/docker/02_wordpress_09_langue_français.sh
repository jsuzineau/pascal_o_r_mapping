#!/bin/bash
source "$(dirname "$0")/_instance.sh"

dc exec wpcli wp language core install fr_FR --allow-root
dc exec wpcli wp site switch-language fr_FR --allow-root
