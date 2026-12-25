=== Multisite REST API ===
Contributors: brettkrueger, umajeric, amydinsyahira
Tags: json, api, multisite
Requires at least: 5.1
Requires PHP: 7.0
Tested up to: 7.2
Stable tag: 1.4.0
License: GPLv2 or later
License URI: http://www.gnu.org/licenses/gpl-2.0.html

REST API endpoints for creating, listing, updating and deleting the sites of a WordPress multisite network.

== Description ==

This plugin provides several endpoints for creating, listing, updating, and deleting WordPress multisites. It aims to make headless WordPress multisite environments not only possible, but practical.

Take a look at our [github page](http://github.com/brettkrueger/multisite-rest-api/) for the full documentation.

== Authentication ==

All endpoints require authentication from an existing WordPress user; a request without it gets a 401.
Application Passwords, which are built into WordPress, work out of the box. JWT works through something like [simple-jwt-login](https://wordpress.org/plugins/simple-jwt-login/). Setup steps for both are in the documentation on our [github page](http://github.com/brettkrueger/multisite-rest-api/).

== Frequently Asked Questions ==

= Where is the documentation for the API? =

Take a look at our [github page](http://github.com/brettkrueger/multisite-rest-api/) for the full documentation.

== Upgrade Notice ==

= 1.4.0 =
Security fix: the site list is no longer returned to unauthenticated requests. Unauthenticated requests now get a 401.

== Changelog ==

= 1.4.0 =
* Security: every endpoint now requires a logged-in user. `GET /sites` used to return the full site list to anyone, including users who should only see their own sites.
* Super admins can fetch a single site they are not a member of.
* Assigning a user reports an error for an unknown site or user instead of success, and uses the site's default role when `role` is left out.
* Fixes the PHP 8 warnings and WordPress deprecation notices the plugin produced.
* Tested with WordPress 7.2 and PHP 8.6.
* Documentation: Application Passwords, JWT setup and corrected examples.

= 1.3.0 =
* Get or create a new user when creating a site

= 1.2.1 =
* Fix versioning in SVN

= 1.2.0 =
* General quality of life improvements 

= 1.1.0 =
* Adding assign function and GET specification for /sites endpoint.

= 1.0.0 =
* Create, List, Update, Delete multisites.

