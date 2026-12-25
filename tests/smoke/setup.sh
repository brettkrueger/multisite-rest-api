#!/usr/bin/env bash
# Installs a subdirectory multisite in the wmra-test stack and seeds test users/sites.
set -euo pipefail
cd "$(dirname "$0")"
C=wmra-test-wp-1
w() { docker exec -u www-data "$C" wp "$@"; }
for i in $(seq 1 30); do docker exec "$C" test -f /var/www/html/wp-config.php && break; sleep 1; done
w core multisite-install --url=http://localhost --title=Network --admin_user=admin --admin_password=adminpass --admin_email=admin@example.com --skip-email | tail -2
docker exec -i -u www-data "$C" sh -c 'cat > /var/www/html/.htaccess' <<'EOF'
RewriteEngine On
RewriteRule .* - [E=HTTP_AUTHORIZATION:%{HTTP:Authorization}]
RewriteBase /
RewriteRule ^index\.php$ - [L]
RewriteRule ^([_0-9a-zA-Z-]+/)?wp-admin$ $1wp-admin/ [R=301,L]
RewriteCond %{REQUEST_FILENAME} -f [OR]
RewriteCond %{REQUEST_FILENAME} -d
RewriteRule ^ - [L]
RewriteRule ^([_0-9a-zA-Z-]+/)?(wp-(content|admin|includes).*) $2 [L]
RewriteRule ^([_0-9a-zA-Z-]+/)?(.*\.php)$ $2 [L]
RewriteRule . index.php [L]
EOF
echo "WordPress $(w core version)"
w plugin activate multisite-rest-api --network | tail -1
w site create --slug=second --title=Second | tail -1
w site create --slug=third --title=Third | tail -1
# member: subscriber on site 1 only. outsider: network user on no site.
w user create member member@example.com --role=subscriber --user_pass=memberpass | tail -1
w user create outsider outsider@example.com --user_pass=outsiderpass | tail -1
# outsider belongs to no site; admin is a super admin who is not a member of site 3.
w eval 'remove_user_from_blog(3,1); remove_user_from_blog(1,3);'
for u in admin member outsider; do
  printf '%s:%s\n' "$u" "$(w user application-password create "$u" smoke --porcelain)"
done > creds.txt
cat creds.txt | cut -d: -f1
w user list --fields=ID,user_login --network
w site list --fields=blog_id,url
