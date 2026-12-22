use strict;
use warnings;

use Test::More;

BEGIN {
  use_ok 'TUI::Dialogs::Dialog';
  use_ok 'TUI::Drivers::Const', qw(
    evKeyDown
    evMouseDown
    kbDown
    kbEnter
    kbEsc
    meDoubleClick
  );
  use_ok 'TUI::Drivers::Event';
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Views::Const', qw( sfModal sfSelected );
  use_ok 'TUI::Visuals::Combo::Item';
  use_ok 'TUI::Visuals::Combo::Simple::Viewer';
}

subtest 'embedded list selection' => sub {
  my $items = new_TComboItem(
    'Alpha', 1, new_TComboItem( 'Beta', 2, undef ),
  );
  my $viewer = TUI::Visuals::Combo::Simple::Viewer->new(
    bounds => new_TRect( 2, 2, 22, 6 ),
    vScrollBar => undef, items => $items, focused => 0,
  );
  my $dialog = new_TDialog( new_TRect( 0, 0, 40, 10 ), 'Test' );
  $dialog->insert( $viewer );
  $dialog->setState( sfModal, 1 );
  $dialog->setState( sfSelected, 1 );

  $viewer->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbDown },
  ) );
  is( $viewer->focused(), 1, 'Down selects the next entry' );

  $viewer->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbEnter },
  ) );
  is( $dialog->endState(), 0, 'Enter does not close the dialog' );

  $viewer->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbEsc },
  ) );
  is( $dialog->endState(), 0, 'Escape does not close the dialog' );

  $viewer->handleEvent( TEvent->new(
    what => evMouseDown,
    mouse => { where => [ 3, 2 ], eventFlags => meDoubleClick },
  ) );
  is( $viewer->focused(), 0, 'double-click selects the clicked entry' );
  is( $dialog->endState(), 0, 'double-click does not close the dialog' );
};

done_testing();
