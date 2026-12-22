use strict;
use warnings;

use Test::More;

BEGIN {
  use_ok 'TUI::Drivers::Const', qw( evKeyDown evNothing kbBack );
  use_ok 'TUI::Drivers::Event';
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Visuals::Combo::Item';
  use_ok 'TUI::Visuals::Combo::Viewer';
}

subtest 'initial-character search' => sub {
  my $items = new_TComboItem(
    'Alpha', 1,
    new_TComboItem( 'Beta', 2, new_TComboItem( 'Bravo', 3, undef ) )
  );
  my $viewer = new_TComboViewer( new_TRect( 0, 0, 20, 4 ), undef, $items, 0 );

  my $key = TEvent->new(
    what => evKeyDown, keyDown => { keyCode => ord 'b' },
  );
  $viewer->handleEvent( $key );
  is( $viewer->focused(), 1, 'initial search moves to matching item' );

  $key = TEvent->new( what => evKeyDown, keyDown => { keyCode => ord 'B' } );
  $viewer->handleEvent( $key );
  is( $viewer->focused(), 2, 'repeated search advances ignoring case' );

  $key = TEvent->new( what => evKeyDown, keyDown => { keyCode => kbBack } );
  $viewer->handleEvent( $key );
  is( $key->{what}, evNothing, 'non-space character is consumed by search' );
};

subtest 'item width' => sub {
  my $viewer = new_TComboViewer(
    new_TRect( 0, 0, 10, 4 ),                  undef,
    new_TComboItem( chr( 0x754c ), 2, undef ), 0
  );
  is( $viewer->itemWidth(), 2, 'viewer measures wide characters in cells' );
};

done_testing();
