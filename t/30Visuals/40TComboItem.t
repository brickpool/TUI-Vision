use strict;
use warnings;

use Test::More;

BEGIN {
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Visuals::Combo::Item';
  use_ok 'TUI::Visuals::Combo::Viewer';
}

subtest 'linked entries' => sub {
  my $items = new_TComboItem(
    'Alpha', 
    7,
    new_TComboItem( 'Beta', 42, undef ),
  );
  my $viewer = new_TComboViewer(
    new_TRect( 0, 0, 20, 4 ), 
    undef, 
    $items, 
    0,
  );

  my $text;
  $viewer->getText( \$text, 0, 20 );
  is( $text, 'Alpha', 'first entry supplies its text' );
  is( $viewer->getValue( 0 ), 7, 'first entry supplies its value' );
  $viewer->getText( \$text, 1, 20 );
  is( $text, 'Beta', 'next entry supplies its text' );
  is( $viewer->getValue( 1 ), 42, 'next entry supplies its value' );
};

done_testing();
