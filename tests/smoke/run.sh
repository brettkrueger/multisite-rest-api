#!/usr/bin/env bash
# Starts a throwaway multisite in Docker, runs the smoke test against this
# checkout of the plugin, and removes the stack again.
#
# usage: tests/smoke/run.sh [wordpress-image]
#   e.g. tests/smoke/run.sh wordpress:7.2-php8.6-apache
set -euo pipefail
cd "$(dirname "$0")"
export WP_IMAGE=${1:-wordpress:apache}
trap 'docker compose down -v >/dev/null 2>&1' EXIT
[ -f wp-cli.phar ] || curl -fsSLo wp-cli.phar https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar
docker compose down -v >/dev/null 2>&1
docker compose up -d >/dev/null 2>&1
docker cp wp-cli.phar wmra-test-wp-1:/usr/local/bin/wp >/dev/null
docker exec wmra-test-wp-1 chmod +x /usr/local/bin/wp
./setup.sh >/dev/null
./smoke.sh
