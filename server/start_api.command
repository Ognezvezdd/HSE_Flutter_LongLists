#!/bin/sh
set -eu

server_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
exec python3 -u "$server_dir/catalog_api.py" "$@"
