#!/usr/bin/env bash
# Exercises every endpoint of the plugin against the wmra-test stack and asserts on status, body and logs.
set -uo pipefail
cd "$(dirname "$0")"
C=wmra-test-wp-1
fail=0; n=0
w() { docker exec -u www-data "$C" wp "$@"; }
# check <desc> <user|-> <METHOD> <path> <status> <body-regex>
check() {
  local desc=$1 user=$2 method=$3 path=$4 want=$5 re=$6 auth=() out code body
  [ "$user" != "-" ] && auth=(-u "$(grep "^$user:" creds.txt)")
  code=$(docker exec "$C" curl -s -o /tmp/body -D /tmp/headers -w '%{http_code}' -X "$method" "${auth[@]}" "http://localhost$path")
  body=$(docker exec "$C" cat /tmp/body)
  n=$((n+1))
  if [ "$code" = "$want" ] && [[ "$body" =~ $re ]]; then echo "ok   - $desc"
  else echo "FAIL - $desc: got HTTP $code ${body:0:200}"; fail=$((fail+1)); fi
  if docker exec "$C" grep -Eiq '^x-wp-(doingitwrong|deprecated)' /tmp/headers; then
    echo "FAIL - $desc: $(docker exec "$C" grep -Ei '^x-wp-(doingitwrong|deprecated)' /tmp/headers | cut -c1-200)"; fail=$((fail+1)); fi
}
eq() { n=$((n+1)); if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1: got '$2', want '$3'"; fail=$((fail+1)); fi; }
ids() { docker exec "$C" cat /tmp/body | grep -o '"blog_id":"[0-9]*"' | grep -o '[0-9]*' | tr '\n' ' '; }
docker exec "$C" sh -c ': > /var/www/html/wp-content/debug.log'
B=/wp-json/wp/v2/sites

# --- read ---
check "unauthenticated list is refused"            -        GET "$B"    401 'rest_forbidden'
check "unauthenticated single is refused"          -        GET "$B/2"  401 'rest_forbidden'
check "user on no site lists nothing"              outsider GET "$B"    200 '^\[\]$'
check "member lists sites"                         member   GET "$B"    200 '"blog_id":"1"'
eq    "member sees only their own site" "$(ids)" "1 "
check "super admin lists sites"                    admin    GET "$B"    200 '"blog_id":"3"'
eq    "super admin sees every site" "$(ids)" "1 2 3 "
check "member reads own site"                      member   GET "$B/1"  200 '"blog_id":"1"'
check "member cannot read another site"            member   GET "$B/2"  200 'Invalid user permissions'
check "super admin reads site they are not on (#20)" admin  GET "$B/3"  200 '"blog_id":"3"'
check "blog_id as query arg"                       admin    GET "$B?blog_id=2" 200 '"path":"\\/second\\/"'
check "non-numeric blog_id is rejected"            admin    GET "$B?blog_id=abc" 400 'rest_invalid_param'

# --- create ---
check "unauthenticated create is refused"          -        POST "$B/create?domain=localhost&path=/hax/" 401 'rest_forbidden'
check "member cannot create"                       member   POST "$B/create?domain=localhost&path=/hax/" 200 'Invalid user permissions'
check "create requires a domain"                   admin    POST "$B/create?path=/x/" 200 'You must provide a domain'
check "create with new owner by email"             admin    POST "$B/create?domain=localhost&path=/fourth/&title=Fourth&email=newowner@example.com" 200 '^4$'
eq    "new owner is admin of the new site" "$(w user get newowner@example.com --field=roles --url=http://localhost/fourth/)" "administrator"
# mu-plugins/capture-mail.php records mail through pre_wp_mail, which WordPress has had since 5.7.
if docker exec "$C" grep -q pre_wp_mail /var/www/html/wp-includes/pluggable.php; then
  eq  "new owner is emailed login details" "$(docker exec "$C" grep -c 'MAIL to=newowner@example.com subject=\[Network\] Login Details' /var/www/html/wp-content/debug.log)" "1"
  eq  "network admin is emailed about the new user" "$(docker exec "$C" grep -c 'MAIL to=admin@example.com subject=\[Network\] New User Registration' /var/www/html/wp-content/debug.log)" "1"
else
  echo "skip - mail checks need WordPress 5.7 or later"
fi
check "create with existing owner by email"        admin    POST "$B/create?domain=localhost&path=/fifth/&email=member@example.com" 200 '^5$'
eq    "existing user owns the new site" "$(w user get member --field=roles --url=http://localhost/fifth/)" "administrator"
check "create with invalid email"                  admin    POST "$B/create?domain=localhost&path=/bad/&email=notanemail" 200 'Email is invalid'
check "create without email uses caller"           admin    POST "$B/create?domain=localhost&path=/sixth/" 200 '^6$'
check "duplicate site is an error"                 admin    POST "$B/create?domain=localhost&path=/sixth/" 500 'blog_taken'

# --- assign ---
check "unauthenticated assign is refused"          -        PATCH "$B/assign?user_id=3&blog_id=2&role=editor" 401 'rest_forbidden'
check "member cannot assign"                       member   PATCH "$B/assign?user_id=2&blog_id=2&role=administrator" 200 'Invalid user permissions'
eq    "member was not added" "$(w eval 'echo (int) is_user_member_of_blog(2,2);')" "0"
check "assign with role (#25)"                     admin    PATCH "$B/assign?user_id=3&blog_id=2&role=editor" 200 'User 3 added to blog id 2'
eq    "user has the requested role" "$(w user get 3 --field=roles --url=http://localhost/second/)" "editor"
check "assign without role uses site default"      admin    PATCH "$B/assign?user_id=3&blog_id=3" 200 'User 3 added to blog id 3'
eq    "user has the default role" "$(w user get 3 --field=roles --url=http://localhost/third/)" "subscriber"
check "assign without user_id uses caller"         admin    PATCH "$B/assign?blog_id=3&role=administrator" 200 'User 1 added to blog id 3'
check "assign without blog_id is an error"         admin    PATCH "$B/assign?user_id=3" 200 'You must provide a valid blog_id'
check "assign to missing site is an error"         admin    PATCH "$B/assign?user_id=3&blog_id=999" 200 'You must provide a valid blog_id'
check "assign missing user is an error"            admin    PATCH "$B/assign?user_id=999&blog_id=2&role=editor" 500 'user_does_not_exist'

# --- update ---
check "unauthenticated update is refused"          -        PUT "$B/update?blog_id=2&option=blogname&value=Hax" 401 'rest_forbidden'
check "member cannot update"                       member   PUT "$B/update?blog_id=2&option=blogname&value=Hax" 200 'Invalid user permissions'
check "update option"                              admin    PUT "$B/update?blog_id=2&option=blogname&value=TESTING_2" 200 '^true$'
eq    "option was written" "$(w option get blogname --url=http://localhost/second/)" "TESTING_2"

# --- delete ---
check "unauthenticated delete is refused"          -        DELETE "$B/delete/6" 401 'rest_forbidden'
check "member cannot delete"                       member   DELETE "$B/delete/6" 200 'Invalid user permissions'
check "delete by path"                             admin    DELETE "$B/delete/6" 200 '"blog_id":"6"'
check "delete by query arg"                        admin    DELETE "$B/delete?blog_id=5" 200 '"blog_id":"5"'
check "delete missing site is an error"            admin    DELETE "$B/delete/999" 500 'site_not_exist'
eq    "remaining sites" "$(w site list --field=blog_id | tr '\n' ' ')" "1 2 3 4 "

# --- logs ---
noise=$(docker exec "$C" sh -c 'grep -v "^\[[^]]*\] MAIL " /var/www/html/wp-content/debug.log | grep -v "unexpected error occurred" | sed -E "s/^\[[^]]+\] //" | sort | uniq -c')
eq "no PHP warnings, notices or deprecations logged" "$noise" ""
echo "---"; echo "$n checks, $fail failed  ($(docker exec "$C" php -r 'echo "PHP ".PHP_VERSION;'), WordPress $(w core version))"
exit $((fail > 0))
