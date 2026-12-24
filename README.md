## Multisite REST API ##  
Contributors: brettkrueger, umajeric, amydinsyahira  
Tags: json, api, multisite  
Requires at least: 5.1  
Requires PHP: 7.0  
Tested up to: 7.2  
Stable tag: v1.4.0  
License: GPLv2 or later  
License URI: http://www.gnu.org/licenses/gpl-2.0.html  

## Description ##  

This plugin provides several endpoints for creating, listing, updating, and deleting WordPress multisites. It aims to make headless WordPress multisite environments not only possible, but practical.  

## Installation ##  

You can install this using all the usual methods. The only difference is that this plugin **must be network activated**.  

### Using The WordPress Dashboard ###  

1. Navigate to 'Add New' in the plugins dashboard
2. Search for 'multisite rest api'
3. Click 'Install Now'
4. Network Activate the plugin in the Plugin dashboard

### Uploading in WordPress Dashboard ###

1. Navigate to 'Add New' in the plugins dashboard
2. Navigate to the 'Upload' area
3. Select `multisite-rest-api.zip` from your computer
4. Click 'Install Now'
5. Network Activate the plugin in the Plugin dashboard

### Using FTP ###

1. Download `multisite-rest-api.zip`
2. Extract the `multisite-rest-api` directory to your computer
3. Upload the `multisite-rest-api` directory to the `/wp-content/plugins/` directory
4. Network Activate the plugin in the Plugin dashboard

## Upgrade Notice ##

### 1.4.0 ###
Security fix: the site list is no longer returned to unauthenticated requests. Unauthenticated requests now get a 401.

## Changelog ##

### 1.4.0 ###
* Security: every endpoint now requires a logged-in user. `GET /sites` used to return the full site list to anyone, including users who should only see their own sites.
* Super admins can fetch a single site they are not a member of.
* Assigning a user reports an error for an unknown site or user instead of success, and uses the site's default role when `role` is left out.
* Fixes the PHP 8 warnings and WordPress deprecation notices the plugin produced.
* Tested with WordPress 7.2 and PHP 8.6.
* Documentation: Application Passwords, JWT setup and corrected examples.

### 1.3.0 ####
* Get or create a new user when creating a site

### 1.2.1 ####
* Fix versioning in SVN 

### 1.2.0 ###
* General quality of life improvements

### 1.1.0 ###
* Adding assign function and GET specification for /sites endpoint.

### 1.0.0 ###
* Create, List, Update, Delete multisites.

## Authentication ##

All endpoints require authentication from an existing WordPress user; a request without it gets a `401`.
Creating, updating, deleting and assigning need a super admin. Listing returns every site to a super admin and, to anyone else, only the sites they belong to.

Use double quotes around the URL in the examples below. An unquoted `&` ends the command in most shells, which is where errors like `'blog_id' is not recognized as an internal or external command` come from.

### Application Passwords ###

Application Passwords are built into WordPress, so there is nothing to install. Create one on your profile page (Users > Profile > Application Passwords) and send it with HTTP Basic auth:

`curl -u "USERNAME:APPLICATION_PASSWORD" "https://example.com/wp-json/wp/v2/sites"`

This also works with tools that only speak Basic auth, such as the Make.com HTTP module. WordPress only offers Application Passwords on sites served over HTTPS.

### JWT ###

JWT works through a plugin such as [Simple JWT Login](https://wordpress.org/plugins/simple-jwt-login/) (tested with 4.3.3). In its settings:

1. Set a JWT decryption key.
2. Turn on **JWT Middleware for all WordPress endpoints**, so that REST API requests carrying a JWT are authenticated as that user.
3. Turn on **Allow JWT Authentication**.
4. Under **JWT Payload Configuration**, include the field Simple JWT Login uses to find the user (`email` when it logs users in by email). If it is missing you get `Unable to find user property in JWT`.

Request a token. This must be a POST:

`curl -X POST "https://example.com/wp-json/simple-jwt-login/v1/auth" -d "email=EMAIL" -d "password=PASSWORD"`

Then send the `jwt` value from the response with each request:

`curl "https://example.com/wp-json/wp/v2/sites" -H "Authorization: Bearer JWT_TOKEN"`

To check a token, if token validation is turned on in Simple JWT Login:

`curl "https://example.com/wp-json/simple-jwt-login/v1/auth/validate?JWT=JWT_TOKEN"`

Refreshing a token (`/simple-jwt-login/v1/auth/refresh`) is also a POST; a GET answers `No route was found matching the URL and request method`.
On a site without pretty permalinks, replace `/wp-json/ROUTE?ARGS` with `/?rest_route=/ROUTE&ARGS`.

The examples below use a JWT. With an Application Password, swap the `-H "Authorization: ..."` part for `-u "USERNAME:APPLICATION_PASSWORD"`.


### List Site(s) ###
- **Endpoint:** /wp-json/wp/v2/sites
- **Method:** GET
- **Args:** ["blog_id"]
- **Examples:**  
`curl "https://example.com/wp-json/wp/v2/sites" -H "Authorization: Bearer JWT_TOKEN"`  
`curl "https://example.com/wp-json/wp/v2/sites/13" -H "Authorization: Bearer JWT_TOKEN"`  

### Create Site ###
- **Endpoint:** /wp-json/wp/v2/sites/create
- **Method:** POST
- **Args:** ["domain", "path", "title", "email", "password" (password will be random if empty and notify to user via email), "user_id" (the site's owner when no email is given; defaults to the current user)]
- **Examples:**  
`curl -X POST "https://example.com/wp-json/wp/v2/sites/create?domain=DOMAIN&path=PATH&title=TITLE&email=EMAIL&password=PASSWORD" -H "Authorization: Bearer JWT_TOKEN"`

### Update Site ###
- **Endpoint:** /wp-json/wp/v2/sites/update
- **Method:** PUT
- **Args:** ["blog_id", "option", "value"] (sets one site option per request, such as `blogname` or `admin_email`)
- **Examples:**  
`curl -X PUT "https://example.com/wp-json/wp/v2/sites/update?blog_id=13&option=blogname&value=TESTING_13" -H "Authorization: Bearer JWT_TOKEN"`

### Delete Site ###
- **Endpoint:** /wp-json/wp/v2/sites/delete/{blog_id}
- **Method:** DELETE
- **Args:** ["blog_id"]
- **Examples:**  
`curl -X DELETE "https://example.com/wp-json/wp/v2/sites/delete?blog_id=13" -H "Authorization: Bearer JWT_TOKEN"`  
`curl -X DELETE "https://example.com/wp-json/wp/v2/sites/delete/13" -H "Authorization: Bearer JWT_TOKEN"`  

### Assign User to Site ###  
- **Endpoint:** /wp-json/wp/v2/sites/assign
- **Method:** PATCH  
- **ARGS:** ["blog_id", "user_id" (defaults to current user_id), "role" (defaults to the site's default role)]  
- **Examples:**  
`curl -X PATCH "https://example.com/wp-json/wp/v2/sites/assign?blog_id=13" -H "Authorization: Bearer JWT_TOKEN"`  
`curl -X PATCH "https://example.com/wp-json/wp/v2/sites/assign?user_id=3&blog_id=13&role=editor" -H "Authorization: Bearer JWT_TOKEN"`  

## Development ##

`tests/smoke/run.sh` starts a throwaway multisite in Docker and calls every endpoint as an anonymous visitor, an ordinary user and a super admin. It needs Docker and curl. Pass a `wordpress` image tag to test a specific version:

`tests/smoke/run.sh wordpress:7.2-php8.6-apache`
