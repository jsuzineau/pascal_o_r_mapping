#!/bin/bash
source "$(dirname "$0")/_instance.sh"

dc stop
dc start
