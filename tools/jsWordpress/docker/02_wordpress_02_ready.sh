#!/bin/bash
source "$(dirname "$0")/_instance.sh"

dc exec wpcli wp core is-installed --allow-root
