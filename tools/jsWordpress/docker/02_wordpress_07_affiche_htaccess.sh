#!/bin/bash
source "$(dirname "$0")/_instance.sh"

dc exec wordpress cat /var/www/html/.htaccess
