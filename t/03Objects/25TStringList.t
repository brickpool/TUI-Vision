use strict;
use warnings;

use Test::More;

use Storable qw( freeze thaw );

BEGIN {
  use_ok 'TUI::Objects';
  use_ok 'TUI::Objects::StrListMaker';
}

my $maker = new_TStrListMaker( 128, 16 );
$maker->put( 1, 'Pass, Do not Go!' );
$maker->put( 2, 'Collect $500!' );
$maker->put( 2, 'Replaced value' );
$maker->put( 100, q(It's ready.) );
$maker->put( 65535, "Last\nentry" );

my $list = thaw( freeze( $maker ) );
isa_ok( $list, TStringList, 'thaw produces a string list' );

is( $list->get(1), 'Pass, Do not Go!', 'gets string by key' );
is( $list->get(2), 'Collect $500!', 'gets another string by key' );
is( $list->get(3), '', 'unknown key returns empty string' );
is( $list->get(100), q(It's ready.), 'preserves quotes in strings' );
is( $list->get(65535), "Last\nentry", 'supports the upper ushort key' );

subtest 'strings are preserved literally' => sub {
  my $maker = new_TStrListMaker( 0, 0 );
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
