#!/bin/sh
set -eu
cd "$(dirname "$0")"
case "${1:-saved}" in
    saved) exec make run ;;
    live)  exec make live ;;
    *) echo 'Use sh start.sh or sh start.sh live.' >&2; exit 2 ;;
esac
