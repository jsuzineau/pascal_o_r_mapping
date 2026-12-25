#!/bin/bash
source "$(dirname "$0")/_instance.sh"

dc exec wpcli wp rewrite structure '/%postname%/' --allow-root
dc exec wpcli wp rewrite flush --allow-root
