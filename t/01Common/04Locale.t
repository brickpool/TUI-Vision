use strict;
use warnings;

use Test::More;
use TUI::Common::Locale qw( loc loc_lang );

subtest 'English and German localization' => sub {
  loc_lang('en');
  is( loc('Colors'), 'Colors', 'English message' );
  is( loc('p'), 'p', 'English lexicon keeps the source text' );

  loc_lang('de');
  is( loc('Colors'), 'Farben', 'German message' );
  is( loc('Confirm'), "Best\x84tigung", 'German text is encoded as CP437' );
  is( loc('~G~roup'), '~G~ruppe', 'menu mnemonic markers are preserved' );
  is( loc('Value not in the range %d to %d'),
    'Wert nicht im Bereich von %d bis %d',
    'printf placeholders are preserved for later formatting' );
  is( loc('p'), '', 'empty German translation is preserved' );
  is( loc('Untranslated message'), 'Untranslated message',
    'unknown messages fall back to their source text' );
  is( loc('Hello [_1]', 'World'), 'Hello World',
    'message arguments are interpolated' );

  loc_lang('en');
  is( loc('Colors'), 'Colors', 'language can be changed again' );
};

subtest 'shared text is translated when loaded' => sub {
  loc_lang('de');
  require TUI::Common::Text;
  is( $TUI::ColorSel::ColorDialog::colors, 'Farben',
    'text globals use the active language at load time' );
  loc_lang('en');
  is( $TUI::ColorSel::ColorDialog::colors, 'Farben',
    'changing the language does not reinitialize text globals' );
};

done_testing();
