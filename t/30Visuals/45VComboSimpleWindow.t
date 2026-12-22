use strict;
use warnings;

use Test::More;
use Storable qw( freeze thaw );

BEGIN {
  use_ok 'TUI::Drivers::Const', qw( evKeyDown kbTab kbShiftTab );
  use_ok 'TUI::Drivers::Event';
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Visuals::Combo::Item';
  use_ok 'TUI::Visuals::Combo::Simple::Window';
}

subtest 'embedded viewer and scrollbar' => sub {
  my $items = new_TComboItem(
    'Alpha', 1,
    new_TComboItem( 'Beta', 2, new_TComboItem( 'Gamma', 3, undef ) )
  );
  my $window = TUI::Visuals::Combo::Simple::Window->new(
    bounds => new_TRect( 0, 0, 20, 6 ), items => $items, focused => 1,
  );
  is( $window->getSelection(), 1, 'embedded viewer has the initial selection' );
  $window->viewer()->vScrollBar()->setValue( 2 );
  is( $window->getSelection(), 2, 'scrollbar updates the embedded viewer' );

  my $restored = thaw( freeze( $window ) );
  is( $restored->getSelection(), 2, 'embedded selection survives round trip' );
  $restored->viewer()->vScrollBar()->setValue( 0 );
  is( $restored->getSelection(), 0, 'restored scrollbar updates the viewer' );
};

subtest 'dialog focus traversal' => sub {
  my $window = TUI::Visuals::Combo::Simple::Window->new(
    bounds => new_TRect( 0, 0, 20, 6 ), items => undef, focused => 0,
  );
  for my $keyCode ( kbTab, kbShiftTab ) {
    my $event = TEvent->new(
      what => evKeyDown, keyDown => { keyCode => $keyCode },
    );
    $window->handleEvent( $event );
    is( $event->{what}, evKeyDown, 'focus traversal reaches the dialog' );
  }
};

done_testing();
