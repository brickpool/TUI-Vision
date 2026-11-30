use strict;
use warnings;

use File::Path qw( make_path );
use File::Spec;
use File::Temp qw( tempdir );
use Test::More;
use TUI::Common::Locale (
  Decode   => 0,
  Encoding => 'cp437',
  Style    => 'gettext',
);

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
  is( loc('  Char: %1 Decimal: %2 Hex %3     ', 'x', 42, '2A'),
    ' Zeichen: x Dezimal: 42 Hex 2A   ',
    'gettext placeholders are interpolated after translation' );
  is( loc('p'), '', 'empty German translation is preserved' );
  is( loc('Untranslated message'), 'Untranslated message',
    'unknown messages fall back to their source text' );
  is( loc('Hello [_1]', 'World'), 'Hello World',
    'message arguments are interpolated' );

  loc_lang('en');
  is( loc('Colors'), 'Colors', 'language can be changed again' );
};

subtest 'locale loading and encoding options' => sub {
  my $path = tempdir( CLEANUP => 1 );
  my $locale_dir = File::Spec->catdir(
    $path, qw( TUI Common PathOptionTest I18N )
  );
  make_path($locale_dir);

  my $base_file = File::Spec->catfile(
    $path, qw( TUI Common PathOptionTest I18N.pm )
  );
  open my $base, '>', $base_file or die "Cannot write $base_file: $!";
  print {$base} <<'PERL';
package TUI::Common::PathOptionTest::I18N;
use parent 'Locale::Maketext';
1;
PERL
  close $base or die "Cannot close $base_file: $!";

  my $language_file = File::Spec->catfile( $locale_dir, 'de.pm' );
  open my $language, '>', $language_file
    or die "Cannot write $language_file: $!";
  print {$language} <<'PERL';
package TUI::Common::PathOptionTest::I18N::de;
use parent 'TUI::Common::PathOptionTest::I18N';
our %Lexicon = (
  _AUTO => 1,
  'Path message' => 'Found from Path',
  'CP437 source' => "\x84",
);
1;
PERL
  close $language or die "Cannot close $language_file: $!";

  {
    package TUI::Common::PathOptionTest;
    TUI::Common::Locale->import(
      Class => 'TUI::Common::PathOptionTest',
      Path => $path,
      Decode => 1,
    );
  }
  is( TUI::Common::PathOptionTest::loc('Path message'), 'Found from Path',
    'Path adds a directory for language modules' );

  {
    package TUI::Common::SourceEncodingTest;
    TUI::Common::Locale->import(
      Class => 'TUI::Common::PathOptionTest',
      Path => $path,
      Decode => 1,
      Encoding => 'cp437',
    );
  }
  is( TUI::Common::SourceEncodingTest::loc('CP437 source'), "\x{00e4}",
    'Decode converts lexicon text from its source encoding' );

  {
    package TUI::Common::UnicodeOptionTest;
    TUI::Common::Locale->import(
      Class => 'TUI::Common',
    );
  }
  TUI::Common::UnicodeOptionTest::loc_lang('de');
  is( TUI::Common::UnicodeOptionTest::loc('Confirm'), "Best\x{00e4}tigung",
    'Decode returns Perl Unicode text without encoding it' );

  {
    package TUI::Common::Utf8EncodingTest;
    TUI::Common::Locale->import(
      Class => 'TUI::Common',
      Decode => 0,
      Encoding => 'UTF-8',
    );
  }
  TUI::Common::Utf8EncodingTest::loc_lang('de');
  is( unpack( 'H*', TUI::Common::Utf8EncodingTest::loc('Confirm') ),
    '42657374c3a4746967756e67',
    'Encoding selects the output encoding when Decode is false' );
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
