<?php
// Test harness only: record outgoing mail instead of sending it.
add_filter( 'pre_wp_mail', function ( $null, $atts ) {
	error_log( 'MAIL to=' . implode( ',', (array) $atts['to'] ) . ' subject=' . $atts['subject'] );
	return true;
}, 10, 2 );
