use strict;
use warnings;

use Test::More;

use File::Temp qw( tempdir );
use Storable qw( freeze thaw );

BEGIN {
  use_ok 'TUI::Objects';
  use_ok 'TUI::Objects::StrListMaker';
}

my $includePath = tempdir( CLEANUP => 1 );
local $TUI::Objects::StrListMaker::includePath = $includePath;
local $TUI::Objects::StrListMaker::resourceClass =
  'TUI::Objects::TestStringList::L10N';
local $TUI::Objects::StrListMaker::languageTag = 'de';

my $maker = new_TStrListMaker( 128, 16 );
$maker->put( 1, 'Pass, Do not Go!' );
$maker->put( 2, 'Collect $500!' );
$maker->put( 2, 'Replaced value' );
$maker->put( 100, q(It's ready.) );
$maker->put( 65535, "Last\nentry" );

my $list = thaw( freeze( $maker ) );
isa_ok( $list, TStringList, 'loads generated resource' );

is( $list->get(1), 'Pass, Do not Go!', 'gets string by key' );
is( $list->get(2), 'Collect $500!', 'gets another string by key' );
is( $list->get(3), '', 'unknown key returns empty string' );
is( $list->get(100), q(It's ready.), 'preserves quotes in strings' );
is( $list->get(65535), "Last\nentry", 'supports the upper ushort key' );

my $otherList;
{
  local $TUI::Objects::StrListMaker::languageTag = 'fr';
  my $otherMaker = new_TStrListMaker( 128, 16 );
  $otherMaker->put( 1, 'Another resource' );
  $otherList = thaw( freeze( $otherMaker ) );
}

is( $otherList->get(1), 'Another resource', 'reads a second resource' );
is( $list->get(1), 'Pass, Do not Go!', 'keeps the first resource independent' );

subtest 'loads preferred available language' => sub {
  my $strings = new_TStringList();
  is( $strings->load( 'xx', 'fr' ), $strings, 'load returns the string list' );
  is( $strings->get(1), 'Another resource', 'falls back to the available tag' );

  local $ENV{REQUEST_METHOD} = '';
  local $ENV{LANGUAGE} = 'fr';
  local $ENV{IGNORE_WIN32_LOCALE} = 1;
  my $detected = new_TStringList();
  is( $detected->load(), $detected, 'load without tags returns the list' );
  is( $detected->get(1), 'Another resource', 'loads the detected language' );
};

subtest 'Maketext special characters remain literal' => sub {
  local $TUI::Objects::StrListMaker::languageTag = 'en';
  my $maker = new_TStrListMaker( 128, 16 );
  my @strings = (
    '[brackets]',
    '~~ and ~[ and ~]',
    'A ~ B',
    '[_1]',
  );
  for my $i ( 0 .. $#strings ) {
    $maker->put( $i + 1, $strings[$i] );
  }

  my $list = thaw( freeze( $maker ) );
  for my $i ( 0 .. $#strings ) {
    is( $list->get( $i + 1 ), $strings[$i],
      "preserves literal special characters in string " . ( $i + 1 ) );
  }
};

done_testing();
