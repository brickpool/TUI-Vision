use strict;
use warnings;

use File::Spec;
use File::Temp qw( tempdir );
use Test::More;

BEGIN {
  eval { require Locale::Maketext::Lexicon; 1 }
    or plan skip_all => 'Locale::Maketext::Lexicon is not installed';
}

use TUI::Common::Locale ();

ok( exists $INC{'Locale/Maketext/Lexicon.pm'}, 'Lexicon is available' );
my $path = tempdir( 'tvision locale XXXXXXXX', TMPDIR => 1, CLEANUP => 1 );
my %catalogs = (
  'i_default' => <<'PO',
msgid ""
msgstr "Content-Type: text/plain; charset=UTF-8\n"

msgid "Default message"
msgstr "Default translation"
PO
  en => <<'PO',
msgid ""
msgstr "Content-Type: text/plain; charset=UTF-8\n"

msgid "Colors"
msgstr "Colors"
PO
  de => <<'PO',
msgid ""
msgstr "Content-Type: text/plain; charset=UTF-8\n"

msgid "Colors"
msgstr "Farben"

msgid "Confirm"
msgstr "Best__UMLAUT__tigung"

msgid "~G~roup"
msgstr "~G~ruppe"

msgid "Hello %1"
msgstr "Hallo %1"

msgid "Empty translation"
msgstr ""

#, fuzzy
msgid "Fuzzy translation"
msgstr "Unfinished"
PO
);

for my $lang ( keys %catalogs ) {
  my $file = File::Spec->catfile( $path, "$lang.po" );
  open my $fh, '>:raw', $file or die "Cannot write $file: $!";
  my $content = $catalogs{$lang};
  $content =~ s/__UMLAUT__/\xC3\xA4/g;
  print {$fh} $content or die "Cannot write $file: $!";
  close $fh or die "Cannot close $file: $!";
}

my $loaded = eval {
  {
    package LocaleBackend::Unicode;
    TUI::Common::Locale->import(
      Class => 'LocaleBackend::Resource',
      Path => $path,
      Style => 'gettext',
      Decode => 1,
    );
  }
  {
    package LocaleBackend::Second;
    TUI::Common::Locale->import(
      Class => 'LocaleBackend::Resource',
      Path => $path,
      Style => 'gettext',
      Decode => 1,
    );
  }
  {
    package LocaleBackend::CP437;
    TUI::Common::Locale->import(
      Class => 'LocaleBackend::CP437Resource',
      Path => $path,
      Style => 'gettext',
      Decode => 0,
      Encoding => 'cp437',
    );
  }
  {
    package LocaleBackend::CP437Decoded;
    TUI::Common::Locale->import(
      Class => 'LocaleBackend::CP437DecodedResource',
      Path => $path,
      Style => 'gettext',
      Decode => 1,
      Encoding => 'cp437',
    );
  }
  {
    package LocaleBackend::Maketext;
    TUI::Common::Locale->import(
      Class => 'LocaleBackend::MaketextResource',
      Path => $path,
    );
  }
  1;
};
ok( $loaded, 'catalogs load through TUI::Common::Locale' );
unless ( $loaded ) {
  diag $@;
  done_testing();
  exit;
}

subtest 'catalogs and formatting' => sub {
  ok( LocaleBackend::Unicode::loc_lang('de'), 'select German' );
  is( LocaleBackend::Unicode::loc('Colors'), 'Farben', 'German translation' );
  is( LocaleBackend::Unicode::loc('Confirm'), "Best\x{e4}tigung",
    'UTF-8 catalog is decoded to characters' );
  is( LocaleBackend::Unicode::loc('~G~roup'), '~G~ruppe',
    'gettext preserves mnemonic markers' );
  is( LocaleBackend::Unicode::loc('Hello %1', 'Welt'), 'Hallo Welt',
    'gettext interpolates translated messages' );
  is( LocaleBackend::Unicode::loc('Default message'), 'Default translation',
    'missing entry falls back to i-default' );
  is( LocaleBackend::Unicode::loc('Unknown %1', 'value'), 'Unknown value',
    'unknown entry falls back to the formatted source' );
  is( LocaleBackend::Unicode::loc('Empty translation'), 'Empty translation',
    'empty translation falls back to the source' );
  is( LocaleBackend::Unicode::loc('Fuzzy translation'), 'Fuzzy translation',
    'fuzzy translation is ignored' );
};

subtest 'imports and output encoding' => sub {
  is( LocaleBackend::Second::loc('Colors'), 'Farben',
    'second import uses the cached localization function' );
  ok( LocaleBackend::Second::loc_lang('en'),
    'second import provides a language function' );
  is( LocaleBackend::Unicode::loc('Colors'), 'Colors',
    'second language function changes the shared language' );
  ok( LocaleBackend::CP437::loc_lang('de'), 'select German for encoded text' );
  is( LocaleBackend::CP437::loc('Confirm'), "Best\x84tigung",
    'Encoding implies decoding even when Decode is false' );
  ok( LocaleBackend::CP437Decoded::loc_lang('de'), 'select German' );
  is( LocaleBackend::CP437Decoded::loc('Confirm'), "Best\x84tigung",
    'Encoding also applies when Decode is true' );
  ok( LocaleBackend::Unicode::loc_lang('en'), 'select English' );
  is( LocaleBackend::Unicode::loc('Colors'), 'Colors',
    'first language function changes the language' );
  is( LocaleBackend::Second::loc('Colors'), 'Colors',
    'cached function uses the changed language' );
  is( LocaleBackend::Unicode::loc('Default message'), 'Default translation',
    'English also falls back to i-default' );
  ok( LocaleBackend::Unicode::loc_lang('de'), 'switch back to German' );
  is( LocaleBackend::Second::loc('Colors'), 'Farben',
    'cached function observes the first language function' );
};

subtest 'language preferences' => sub {
  ok( LocaleBackend::Unicode::loc_lang('de-AT'),
    'select a regional language' );
  is( LocaleBackend::Unicode::loc('Colors'), 'Farben',
    'regional language falls back to German' );
  ok( LocaleBackend::Unicode::loc_lang('fr', 'de'),
    'select from a preference list' );
  is( LocaleBackend::Unicode::loc('Colors'), 'Farben',
    'preference list selects an available language' );
};

subtest 'calling package defaults to resource class' => sub {
  {
    package LocaleBackend::CallerOne;
    TUI::Common::Locale->import( Path => $path, Decode => 1 );
  }
  {
    package LocaleBackend::CallerTwo;
    TUI::Common::Locale->import( Path => $path, Decode => 1 );
  }
  ok( LocaleBackend::CallerOne::loc_lang('de'), 'first caller selects German' );
  ok( LocaleBackend::CallerTwo::loc_lang('en'), 'second caller selects English' );
  is( LocaleBackend::CallerOne::loc('Colors'), 'Farben',
    'first caller retains its language' );
  is( LocaleBackend::CallerTwo::loc('Colors'), 'Colors',
    'second caller has an independent resource class' );
};

subtest 'maketext style' => sub {
  ok( LocaleBackend::Maketext::loc_lang('de'), 'select German' );
  is( LocaleBackend::Maketext::loc('Hello [_1]', 'Welt'), 'Hallo Welt',
    'maketext uses the gettext-style catalog entry' );
  is( LocaleBackend::Unicode::loc('Colors'), 'Farben',
    'another resource does not change the selected language' );
};

subtest 'catalog charset' => sub {
  my $dir = tempdir( CLEANUP => 1 );
  my $file = File::Spec->catfile( $dir, 'de.po' );
  open my $fh, '>:raw', $file or die "Cannot write $file: $!";
  print {$fh} <<'PO' or die "Cannot write $file: $!";
msgid ""
msgstr "Content-Type: text/plain; charset=ISO-8859-1\n"

msgid "Confirm"
PO
  print {$fh} "msgstr \"Best\xE4tigung\"\n"
    or die "Cannot write $file: $!";
  close $fh or die "Cannot close $file: $!";

  {
    package LocaleBackend::Latin1;
    TUI::Common::Locale->import(
      Class => 'LocaleBackend::Latin1Resource',
      Path => $dir,
      Decode => 1,
    );
  }
  ok( LocaleBackend::Latin1::loc_lang('de'), 'select German' );
  is( LocaleBackend::Latin1::loc('Confirm'), "Best\x{e4}tigung",
    'catalog text is decoded using the header charset' );
};

subtest 'default Decode option' => sub {
  {
    package LocaleBackend::DefaultDecode;
    TUI::Common::Locale->import(
      Class => 'LocaleBackend::DefaultDecodeResource',
      Path => $path,
    );
  }
  ok( LocaleBackend::DefaultDecode::loc_lang('de'), 'select German' );
  is( unpack( 'H*', LocaleBackend::DefaultDecode::loc('Confirm') ),
    '42657374c3a4746967756e67',
    'catalog text remains in its source encoding by default' );
};

subtest 'locale output encoding' => sub {
  {
    package LocaleBackend::LocaleEncoding;
    TUI::Common::Locale->import(
      Class => 'LocaleBackend::LocaleEncodingResource',
      Path => $path,
      Encoding => 'locale',
    );
  }
  ok( LocaleBackend::LocaleEncoding::loc_lang('de'), 'select German' );
  is( LocaleBackend::LocaleEncoding::loc('Colors'), 'Farben',
    'locale encoding permits translated catalog text' );
};

subtest 'invalid catalog encoding' => sub {
  my $dir = tempdir( CLEANUP => 1 );
  my $english = File::Spec->catfile( $dir, 'en.po' );
  open my $en, '>:raw', $english or die "Cannot write $english: $!";
  print {$en} <<'PO' or die "Cannot write $english: $!";
msgid ""
msgstr "Content-Type: text/plain; charset=UTF-8\n"

msgid "Message"
msgstr "Message"
PO
  close $en or die "Cannot close $english: $!";

  my $file = File::Spec->catfile( $dir, 'de.po' );
  open my $fh, '>:raw', $file or die "Cannot write $file: $!";
  print {$fh} <<'PO' or die "Cannot write $file: $!";
msgid ""
msgstr "Content-Type: text/plain; charset=not-an-encoding\n"

msgid "Message"
msgstr "Nachricht"
PO
  close $fh or die "Cannot close $file: $!";

  local $ENV{LANGUAGE} = 'en';
  local $ENV{LC_ALL} = 'en';
  local $ENV{LC_MESSAGES} = 'en';
  local $ENV{LANG} = 'en';
  {
    package LocaleBackend::InvalidEncoding;
    TUI::Common::Locale->import(
      Class => 'LocaleBackend::InvalidEncodingResource',
      Path => $dir,
      Decode => 1,
    );
  }
  my $ok = eval { LocaleBackend::InvalidEncoding::loc_lang('de'); 1 };
  ok( !$ok, 'invalid charset is reported when selecting the language' );
  like( $@, qr/not-an-encoding/i, 'error identifies the invalid charset' );
};

subtest 'invalid charset at initialization' => sub {
  my $dir = tempdir( CLEANUP => 1 );
  my $file = File::Spec->catfile( $dir, 'de.po' );
  open my $fh, '>:raw', $file or die "Cannot write $file: $!";
  print {$fh} <<'PO' or die "Cannot write $file: $!";
msgid ""
msgstr "Content-Type: text/plain; charset=not-an-encoding\n"

msgid "Message"
msgstr "Nachricht"
PO
  close $fh or die "Cannot close $file: $!";

  local $ENV{LANGUAGE} = 'de';
  local $ENV{LC_ALL} = 'de';
  local $ENV{LC_MESSAGES} = 'de';
  local $ENV{LANG} = 'de';
  {
    package LocaleBackend::InvalidInitial;
    TUI::Common::Locale->import(
      Class => 'LocaleBackend::InvalidInitialResource',
      Path => $dir,
      Decode => 1,
    );
  }
  is( LocaleBackend::InvalidInitial::loc('Message'), 'Message',
    'initial load failure falls back to default localization' );
};

subtest 'hyphenated default catalog' => sub {
  my $dir = tempdir( CLEANUP => 1 );
  my $file = File::Spec->catfile( $dir, 'i-default.po' );
  open my $fh, '>:raw', $file or die "Cannot write $file: $!";
  print {$fh} qq{msgid "Message"\nmsgstr "Default"\n}
    or die "Cannot write $file: $!";
  close $fh or die "Cannot close $file: $!";
  my $ok = eval {
    {
      package LocaleBackend::HyphenDefault;
      TUI::Common::Locale->import(
        Class => 'LocaleBackend::HyphenDefaultResource',
        Path => $dir,
      );
    }
    1;
  };
  ok( !$ok, 'hyphenated default catalog is rejected' );
};


ok( !exists $INC{'Locale/PO.pm'}, 'Locale::PO was not selected' );

done_testing();
