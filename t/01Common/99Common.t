use strict;
use warnings;

use Test::More;

BEGIN {
  use_ok 'TUI::Common';
}

ok( defined &INT_MAX, 'INT_MAX imported' );
is( $TUI::Dialogs::RadioButtons::button, ' ( ) ',
  'common loads the shared text globals' );
loc_lang('de');
is( loc('Colors'), 'Farben', 'common imports the localization functions' );
loc_lang('en');
is( loc('Colors'), 'Colors', 'common can select English' );

done_testing();
