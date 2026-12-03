use strict;
use warnings;

use File::Temp qw( tempdir );
use Test::More;

BEGIN {
  use_ok 'TUI::Common::Locale', ();
}

my $path = tempdir( CLEANUP => 1 );
{
  package LocaleGeneral::First;
  TUI::Common::Locale->import(
    Class => 'LocaleGeneral::Resource',
    Path => $path,
    Export => 'translate',
  );
}

ok( defined &LocaleGeneral::First::translate, 'custom export is installed' );
ok( defined &LocaleGeneral::First::translate_lang,
  'language export follows custom name' );
ok( LocaleGeneral::First::translate_lang('en'), 'language can be selected' );
is( LocaleGeneral::First::translate('Hello [_1]', 'World'), 'Hello World',
  'untranslated text is formatted' );

done_testing();
