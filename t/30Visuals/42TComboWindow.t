use strict;
use warnings;

use Test::More;
use Storable qw( freeze thaw );

BEGIN {
  use_ok 'TUI::Drivers::Const', qw(
    evKeyDown
    evMouseDown
    kbEnter
    kbEsc
  );
  use_ok 'TUI::Drivers::Event';
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Views::Const', qw(
    cmOK
    cmCancel
    sfModal
    sfSelected
  );
  use_ok 'TUI::Visuals::Combo::Item';
  use_ok 'TUI::Visuals::Combo::Window';
}

subtest 'popup navigation and cancellation' => sub {
  my $items = new_TComboItem(
    'Alpha', 1,
    new_TComboItem( 'Beta', 2, new_TComboItem( 'Bravo', 3, undef ) )
  );
  my $window = new_TComboWindow( new_TRect( 0, 0, 20, 6 ), $items, 0 );
  $window->setState( sfModal, 1 );
  my $key = TEvent->new(
    what => evKeyDown, keyDown => { keyCode => ord 'b' },
  );
  $window->handleEvent( $key );
  is( $window->getSelection(), 1, 'initial search moves to matching item' );
  $key = TEvent->new( what => evKeyDown, keyDown => { keyCode => ord 'B' } );
  $window->handleEvent( $key );
  is( $window->getSelection(), 2, 'repeated search advances ignoring case' );
  $key = TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEnter } );
  $window->handleEvent( $key );
  is( $window->endState(), cmOK, 'Enter accepts popup selection' );

  $window = new_TComboWindow( new_TRect( 0, 0, 20, 6 ), $items, 0 );
  $window->setState( sfModal, 1 );
  $key = TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } );
  $window->handleEvent( $key );
  is( $window->endState(), cmCancel, 'Escape cancels popup selection' );

  $window = new_TComboWindow( new_TRect( 0, 0, 20, 6 ), $items, 0 );
  $window->setState( sfModal,    1 );
  $window->setState( sfSelected, 1 );
  my $outside = TEvent->new(
    what => evMouseDown, mouse => { where => [ 25, 8 ] },
  );
  $window->handleEvent( $outside );
  is( $window->endState(), cmCancel, 'outside click cancels popup selection' );
}; #/ 'popup navigation and cancellation' => sub

subtest 'persistence' => sub {
  my $items = new_TComboItem(
    'Alpha', 1,
    new_TComboItem( 'Beta', 2, undef )
  );
  my $window   = new_TComboWindow( new_TRect( 0, 0, 20, 6 ), $items, 1 );
  my $restored = thaw( freeze( $window ) );
  is( $restored->getSelection(), 1, 'popup preserves selection when restored' );
};

done_testing();
