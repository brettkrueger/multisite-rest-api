<?php
/**
 * Plugin Name: Multisite REST API
 * Plugin URI: https://krux.us/multisite-rest-api/
 * Description: Adds multisite functionality to Rest API
 * Version: 1.4.0
 * Requires at least: 5.1
 * Requires PHP: 7.0
 * Author: Brett Krueger
 * Author URI: https://krux.us
 * License: GPLv2 or later
 * License URI: http://www.gnu.org/licenses/gpl-2.0.html
 */

if ( ! defined( 'ABSPATH' ) ) exit;

/* Setup routes for site management */

add_action( 'rest_api_init', function () {
  register_rest_route('wp/v2', '/sites/?(?P<blog_id>\d+)?', [
    'methods'  => "GET",
    'callback' => 'wmra_sites_callback',
    'permission_callback' => 'is_user_logged_in',
    'args' => [
      'blog_id' => ['type' => 'integer'],
    ],
  ]);
});

add_action( 'rest_api_init', function () {
  register_rest_route('wp/v2', '/sites/create', [
    'methods'  => "POST",
    'callback' => 'wmra_sites_callback',
    'permission_callback' => 'is_user_logged_in',
    'args' => [
      'domain'   => ['type' => 'string'],
      'path'     => ['type' => 'string'],
      'title'    => ['type' => 'string'],
      'email'    => ['type' => 'string'],
      'password' => ['type' => 'string'],
      'user_id'  => ['type' => 'integer'],
    ],
  ]);
});

add_action( 'rest_api_init', function () {
  register_rest_route('wp/v2', '/sites/assign', [
    'methods'  => "PATCH",
    'callback' => 'wmra_sites_callback',
    'permission_callback' => 'is_user_logged_in',
    'args' => [
      'user_id' => ['type' => 'integer'],
      'blog_id' => ['type' => 'integer'],
      'role'    => ['type' => 'string'],
    ],
  ]);
});

add_action( 'rest_api_init', function () {
  register_rest_route('wp/v2', '/sites/update', [
    'methods'  => "PUT",
    'callback' => 'wmra_sites_callback',
    'permission_callback' => 'is_user_logged_in',
    'args' => [
      'blog_id' => ['type' => 'integer'],
      'option'  => ['type' => 'string'],
      'value'   => [],
    ],
  ]);
});

add_action( 'rest_api_init', function () {
  register_rest_route('wp/v2', '/sites/delete/?(?P<blog_id>\d+)?', [
    'methods'  => "DELETE",
    'callback' => 'wmra_sites_callback',
    'permission_callback' => 'is_user_logged_in',
    'args' => [
      'blog_id' => ['type' => 'integer'],
    ],
  ]);
});
/* End Site Route setup */

/**
 * Creates a new user if one doesn't already exist.
 * If it does exist, just returns the existing user's id.
 * Sanitizes email address automatically.
 * @param dirty_email string An unsanitized email
 * @param username string The username
 * @return user WP_User The Wordpress user object
 */
function get_or_create_user_by_email($dirty_email, $username, $password = null) {
  $email = sanitize_email($dirty_email);
  if ($email === "") return false;
  $user = get_user_by('email', $email);
  if ($user) return $user;
  // if the email doesn't exist, lets check for the login
  // which we create from the domain
  $user = get_user_by('login', $username);
  if ($user) return $user;
  // Create a new user with a random password
  if ($password === null) $password = wp_generate_password(12, false);
  $user_id = wpmu_create_user($username, $password, $email);
  // Its possible for the $user_id to be false here, but it seems to
  // be only in extreme cases where the database is failing or some
  // other odd circumstance happens
  if (! $user_id) return false;
  wp_new_user_notification($user_id, null, 'both');
  return (get_user_by('id', $user_id));
}

/* Begin Sites Callback */
function wmra_sites_callback( $request ) {
    if ( is_multisite() ) {
      $params = $request->get_params();
      $route = $request->get_route();
      $user = get_current_user_id();
      $site_id = $params["blog_id"] ?? null;
      if($request->get_method() === 'GET' && preg_match("/sites\/?/", $route, $matches)) {
        if(! empty($params["blog_id"]) || (preg_match("/sites\/\d\/?/", $route, $matches))) {
          if(! current_user_can('manage_sites') && ! is_user_member_of_blog($user, $site_id)) {
            return rest_ensure_response('Invalid user permissions.');
          } else {
            return rest_ensure_response( get_site( $site_id ));
          }
        }
        elseif(preg_match("/sites\/?$/", $route, $matches)) {
          if(! current_user_can('create_sites')) {
            $user_sites = get_blogs_of_user( $user );
            if(! $user_sites) {
              return rest_ensure_response( [] );
            }
            return rest_ensure_response( get_sites( [ 'site__in' => wp_list_pluck( $user_sites, 'userblog_id' ) ] ));
          } else {
            return rest_ensure_response( get_sites());
          }
        }
      }
      elseif (preg_match("/sites\/create/", $route, $matches)) {
        if(! current_user_can('create_sites')){
          return rest_ensure_response('Invalid user permissions.');
          die();
        } else {
          if(empty($params["domain"])) {
            return rest_ensure_response('You must provide a domain.');
            die();
          } else {
            $domain = $params["domain"];
          }
          if(empty($params["path"])) {
            $path = '/';
          } else {
            $path = $params["path"];
          }
          if (empty($params["title"])) {
            $title = $domain;
          } else {
            $title = $params["title"];
          }
          if (empty($params["user_id"])) {
            $user_id = $user;
          } else {
            $user_id = $params["user_id"];
          }
          if (! empty($params["email"])) {
            $user = get_or_create_user_by_email($params["email"], $params["email"], ! empty($params["password"]) ? $params["password"] : null);
            if (!$user) {
              return rest_ensure_response('Email is invalid.');
              die();
            }
            $user_id = $user->ID;
          }
          return rest_ensure_response(wpmu_create_blog($domain, $path, $title, $user_id));
        }
      }
      elseif (preg_match("/sites\/assign/", $route, $matches)) {
        if(! current_user_can('update_sites')){
          return rest_ensure_response('Invalid user permissions.');
          die();
        } else {
          if(empty($params["blog_id"]) || ! get_site($params["blog_id"])) {
            return rest_ensure_response('You must provide a valid blog_id.');
          }
          $user_id = $params["user_id"] ?? $user;
          $blog_id = $params["blog_id"];
          $role = ! empty($params["role"]) ? $params["role"] : get_blog_option($blog_id, 'default_role');
          $added = add_user_to_blog( $blog_id, $user_id, $role );
          if(is_wp_error($added)) {
            return $added;
          }
          return rest_ensure_response('User '.$user_id.' added to blog id '.$blog_id.'.');
        }
  	  }
      elseif (preg_match("/sites\/update/", $route, $matches)) {
        if(! current_user_can('update_sites')){
          return rest_ensure_response('Invalid user permissions.');
          die();
        } else {
          $option = $params["option"] ?? null;
          $value = $params["value"] ?? null;
          return rest_ensure_response(update_blog_option($site_id, $option, $value));
        }
        return $route;
      }
      elseif (preg_match("/sites\/delete/", $route, $matches)) {
        if(! current_user_can('delete_sites')){
          return rest_ensure_response('Invalid user permissions.');
          die();
        } else {
          return rest_ensure_response(wp_delete_site($site_id));
        }
        return $route;
      }
      else {
        return rest_ensure_response('Invalid REST Route.');
        die();
      }
    } else {
      return rest_ensure_response('This is not a Multisite install. Please enable Multisite to make use of this endpoint.');
      die();
    }
}
/* End Sites Callback */

?>
