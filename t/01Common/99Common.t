use strict;
use warnings;

use Test::More;

BEGIN {
  use_ok 'TUI::Common';
}

ok( defined &INT_MAX, 'INT_MAX imported' );
is( $TUI::Dialogs::RadioButtons::button, ' ( ) ',
  'common loads the shared text globals' );
ok( defined &loc_lang, 'common imports the language function' );
is( loc('Unknown %1', 'value'), 'Unknown value',
  'common imports the localization function' );

done_testing();
