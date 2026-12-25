#!/bin/bash
source "$(dirname "$0")/_instance.sh"

docker inspect $(dc ps -aq) --format '{{.Name}}{{println}}{{range .Mounts}}{{println " " .Source "->" .Destination}}{{end}}'
