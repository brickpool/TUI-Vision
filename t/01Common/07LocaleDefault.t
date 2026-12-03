use strict;
use warnings;

use File::Temp qw( tempdir );
use Test::More;

BEGIN {
  unshift @INC, sub {
    die "Catalog backends are unavailable in this test\n"
      if $_[1] eq 'Locale/Maketext/Lexicon.pm'
      || $_[1] eq 'Locale/PO.pm';
    return;
  };
}

use TUI::Common::Locale ();

my $path = tempdir( CLEANUP => 1 );
{
  package LocaleDefault::Maketext;
  TUI::Common::Locale->import(
    Class => 'LocaleDefault::Maketext',
    Path => $path,
  );
}
{
  package LocaleDefault::Gettext;
  TUI::Common::Locale->import(
    Class => 'LocaleDefault::Gettext',
    Path => $path,
    Style => 'gettext',
  );
}

ok( LocaleDefault::Maketext::loc_lang('de'),
  'language selection is available without a backend' );
is( LocaleDefault::Maketext::loc('Hello [_1]', 'World'), 'Hello World',
  'default maketext interpolation' );
is( LocaleDefault::Gettext::loc('Hello %1', 'World'), 'Hello World',
  'default gettext interpolation' );
ok( !exists $INC{'Locale/Maketext/Lexicon.pm'} && !exists $INC{'Locale/PO.pm'},
  'neither catalog backend was loaded' );

done_testing();
