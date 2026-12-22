use strict;
use warnings;

use Test::More;
use FindBin;
use File::Spec;
use lib File::Spec->catdir( $FindBin::Bin, 'lib' );

BEGIN {
  use_ok 'TUI::Objects::Point';
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Dialogs::Button';
  use_ok 'TUI::Dialogs::Const', qw( bfNormal );
  use_ok 'TUI::Dialogs::Dialog';
  use_ok 'TUI::Dialogs::InputLine';
  use_ok 'TUI::Drivers::Const', qw(
    evKeyDown evMouseDown evMouseUp meDoubleClick :kbXXXX
  );
  use_ok 'TUI::Drivers::Event';
  use_ok 'TUI::Views::CommandSet';
  use_ok 'TUI::Views::Const', qw(
    cmCancel cmNext cmPrev sfActive sfFocused sfModal sfSelected
  );
  use_ok 'TUI::Views::View';
  use_ok 'TUI::Visuals';
  use_ok 'Local::ComboDialog';
}

use Storable qw( freeze thaw );

sub combo {
  my ( $style ) = @_;
  return new_VComboBox( new_TRect( 2, 2, 22, 7 ), $style );
}

subtest 'returning to the combo focuses the input' => sub {
  my $dialog = new_TDialog( new_TRect( 0, 0, 40, 15 ), 'Test' );
  my $box = combo( COMBO_SIMPLE );
  $box->addItem( 'Alpha' );
  $box->addItem( 'Beta' );
  my $cancel = new_TButton(
    new_TRect( 25, 10, 37, 12 ), 'Cancel', cmCancel, bfNormal,
  );
  $dialog->insert( $box );
  $dialog->insert( $cancel );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  my $click = TEvent->new(
    what => evMouseDown,
    mouse => { where => new_TPoint( 3, 5 ), eventFlags => meDoubleClick },
  );
  $dialog->handleEvent( $click );
  is( $box->listIndex(), 1, 'list click selects the second item' );
  $cancel->select();
  $box->select();
  is( $box->selText(), 'Beta', 'returning selects the input text' );
  my $key = TEvent->new(
    what => evKeyDown, keyDown => { keyCode => ord 'a' },
  );
  $dialog->handleEvent( $key );
  is( $box->text(), 'a', 'typing edits the input after returning' );
  is( $box->listIndex(), -1, 'typing clears the list selection' );
};

subtest 'visible list keyboard navigation from input' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
  );
  my $box = combo( 1 );
  $box->addItem( "Item $_" ) for 0 .. 5;
  $box->listIndex( 0 );
  my $next = new_TInputLine( new_TRect( 2, 10, 20, 11 ), 20 );
  $dialog->insert( $box );
  $dialog->insert( $next );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();
  my $input = $box->firstThat(
    sub { $_[0]->isa( 'TUI::Dialogs::InputLine' ) }
  );
  my $window = $box->firstThat(
    sub { $_[0]->isa( 'TUI::Visuals::Combo::Window' ) }
  );
  ok( $input->getState( sfFocused ), 'input has focus on entry' );
  ok( !$window->getState( sfActive ), 'list window is inactive on entry' );

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbUp },
  ) );
  is( $box->listIndex(), 0, 'Up at the first entry keeps the selection' );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbLeft },
  ) );
  is( $box->selStart(), 5, 'returning preserves the cursor at the boundary' );

  for my $step (
    [ kbDown, 1, 'Down selects the next item' ],
    [ kbUp,   0, 'Up selects the previous item' ],
    [ kbPgDn, 2, 'Page Down advances one visible page' ],
    [ kbPgUp, 0, 'Page Up returns one visible page' ],
  ) {
    my $key = TEvent->new(
      what => evKeyDown, keyDown => { keyCode => $step->[0] },
    );
    $dialog->handleEvent( $key );
    is( $box->listIndex(), $step->[1], $step->[2] );
    is( $box->text(), "Item $step->[1]", 'selection updates input text' );
    ok( $window->viewer()->getState( sfFocused ), 'list has focus' );
    ok( $window->getState( sfActive ), 'list window is active' );
  }
  is( $dialog->selectionMessages(), 4, 'each selection broadcasts once' );
  my $up = TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbUp },
  );
  $dialog->handleEvent( $up );
  is( $dialog->selectionMessages(), 4, 'list boundary does not broadcast' );

  my $home = TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbHome },
  );
  $dialog->handleEvent( $home );
  ok( $input->getState( sfFocused ), 'Home returns focus to the input' );
  ok( !$window->getState( sfActive ), 'list window becomes inactive' );
  is( $box->selStart(), 0, 'Home moves to the start of the text' );
  is( $box->listIndex(), 0, 'Home preserves the list selection' );
  my $letter = TEvent->new(
    what => evKeyDown, keyDown => { keyCode => ord 'X' },
  );
  $dialog->handleEvent( $letter );
  is( $box->text(), 'XItem 0', 'Home and typing still edit the input' );
  is( $box->listIndex(), -1, 'typing clears the list selection' );
  is( $dialog->selectionMessages(), 4, 'editing does not broadcast selection' );

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbDown },
  ) );
  is( $box->text(), 'Item 0', 'Down restores the first list entry' );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbEnd },
  ) );
  is( $box->selStart(), 6, 'End moves to the end of the selected text' );
  is( $box->listIndex(), 0, 'End preserves the list selection' );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbBack },
  ) );
  is( $box->text(), 'Item ', 'Backspace edits the selected entry text' );
  is( $box->listIndex(), -1, 'Backspace clears the list selection' );

  $box->listIndex( 1 );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbDel },
  ) );
  is( $box->text(), 'Item 1', 'Delete at the end leaves the text unchanged' );
  is( $box->listIndex(), -1, 'Delete still clears the list selection' );

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbDown },
  ) );
  is( $box->listIndex(), 0, 'Down selects the first list entry again' );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbLeft },
  ) );
  is( $box->selStart(), 5, 'Left returns to the input and moves the cursor' );
  is( $box->listIndex(), 0, 'Left preserves the list selection' );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbRight },
  ) );
  is( $box->selStart(), 6, 'Right moves the text cursor' );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbLeft },
  ) );
  is( $box->selStart(), 5, 'Left moves the text cursor back' );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => ord 'X' },
  ) );
  is( $box->text(), 'Item X0', 'typing continues at the cursor' );
  is( $box->listIndex(), -1, 'typing clears the list selection' );

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbUp },
  ) );
  ok( $window->viewer()->getState( sfFocused ), 'Up returns to the list' );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => ord 'Y' },
  ) );
  is( $box->text(), 'Item 0Y', 'typing directly after Up edits the text' );
  is( $box->listIndex(), -1, 'direct typing clears the list selection' );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbUp },
  ) );
  ok( $window->viewer()->getState( sfFocused ), 'Up focuses the list again' );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbTab },
  ) );
  ok( $next->getState( sfFocused ), 'Tab leaves the complete combo box' );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbShiftTab },
  ) );
  ok( $input->getState( sfFocused ), 'Shift-Tab returns to the input' );
};

subtest 'keyboard navigation after manual input' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
  );
  my $box = combo( 1 );
  $box->addItem( 'Alpha' );
  $box->text( 'Custom' );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();
  my $key = TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbDown },
  );
  $dialog->handleEvent( $key );
  is( $box->listIndex(), 0, 'Down selects the only list item' );
  is( $box->text(), 'Alpha', 'list selection replaces the manual text' );
  is( $dialog->selectionMessages(), 1, 'the selection is broadcast once' );
};

subtest 'Down from input uses the selected index' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
  );
  my $box = combo( 1 );
  $box->addItem( $_ ) for qw( A B C );
  $box->listIndex( 0 );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbDown },
  ) );
  is( $box->listIndex(), 1, 'Down selects the next entry' );
  is( $box->text(), 'B', 'the next entry replaces the input text' );
  my $window = $box->firstThat(
    sub { $_[0]->isa( 'TUI::Visuals::Combo::Window' ) }
  );
  ok( $window->viewer()->getState( sfFocused ), 'the list receives focus' );
  is( $dialog->selectionMessages(), 1, 'selection is broadcast once' );
};

subtest 'Down from input with no list selection' => sub {
  for my $text ( 'A', 'X', '' ) {
    my $dialog = Local::ComboDialog->new(
      bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
    );
    my $box = combo( 1 );
    $box->addItem( $_ ) for qw( A B C );
    $box->listIndex( 2 );
    $dialog->insert( $box );
    $dialog->setState( sfSelected, 1 );
    $dialog->setState( sfFocused, 1 );
    $box->select();
    $box->text( '' );
    if ( length $text ) {
      $dialog->handleEvent( TEvent->new(
        what => evKeyDown, keyDown => { keyCode => ord $text },
      ) );
    }
    is( $box->text(), $text, "input contains '$text'" );
    is( $box->listIndex(), -1, 'input has no list selection' );

    $dialog->handleEvent( TEvent->new(
      what => evKeyDown, keyDown => { keyCode => kbDown },
    ) );
    is( $box->listIndex(), 0, 'Down selects the first entry' );
    is( $box->text(), 'A', 'the first entry replaces the input text' );
    my $window = $box->firstThat(
      sub { $_[0]->isa( 'TUI::Visuals::Combo::Window' ) }
    );
    ok( $window->viewer()->getState( sfFocused ), 'the list receives focus' );
    is( $dialog->selectionMessages(), 1, 'selection is broadcast once' );
  }
};

subtest 'Up from input uses the selected index' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
  );
  my $box = combo( 1 );
  $box->addItem( $_ ) for qw( A B C );
  $box->listIndex( 1 );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbUp },
  ) );
  is( $box->listIndex(), 0, 'Up selects the previous entry' );
  is( $box->text(), 'A', 'the previous entry replaces the input text' );

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbEnd },
  ) );
  $box->listIndex( 2 );
  $box->text( 'X' );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbUp },
  ) );
  is( $box->listIndex(), 0, 'Up without a selection starts at the first entry' );
  is( $box->text(), 'A', 'Up replaces the input text with the first entry' );
  is( $dialog->selectionMessages(), 2, 'each selection is broadcast once' );
};

subtest 'page navigation from input uses the selected index' => sub {
  for my $case (
    [ kbPgDn,  1, 3, 'Page Down from a selection' ],
    [ kbPgUp,  3, 1, 'Page Up from a selection' ],
    [ kbPgDn, -1, 0, 'Page Down without a selection' ],
    [ kbPgUp, -1, 0, 'Page Up without a selection' ],
  ) {
    my ( $keyCode, $initial, $expected, $description ) = @$case;
    my $dialog = Local::ComboDialog->new(
      bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
    );
    my $box = combo( 1 );
    $box->addItem( $_ ) for qw( A B C D E F );
    $box->listIndex( $initial < 0 ? 4 : $initial );
    $dialog->insert( $box );
    $dialog->setState( sfSelected, 1 );
    $dialog->setState( sfFocused, 1 );
    $box->select();
    $box->text( 'X' ) if $initial < 0;
    is( $box->listIndex(), $initial, "$description starts at the index" );

    $dialog->handleEvent( TEvent->new(
      what => evKeyDown, keyDown => { keyCode => $keyCode },
    ) );
    is( $box->listIndex(), $expected, "$description selects the entry" );
    is( $box->text(), $box->list( $expected ), 'entry replaces input text' );
    my $window = $box->firstThat(
      sub { $_[0]->isa( 'TUI::Visuals::Combo::Window' ) }
    );
    ok( $window->viewer()->getState( sfFocused ), 'the list receives focus' );
    is( $dialog->selectionMessages(), 1, 'selection is broadcast once' );
  }
};

subtest 'list focus preserves window commands' => sub {
  my $dialog = new_TDialog( new_TRect( 0, 0, 40, 15 ), 'Test' );
  my $box = combo( 1 );
  $box->addItem( 'Alpha' );
  $box->addItem( 'Beta' );
  $box->listIndex( 0 );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();

  my $commands = TCommandSet->new();
  TView->getCommands( $commands );
  TView->disableCommand( cmNext );
  TView->enableCommand( cmPrev );

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbDown },
  ) );
  ok( !TView->commandEnabled( cmNext ), 'list focus preserves disabled Next' );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbHome },
  ) );
  ok( TView->commandEnabled( cmPrev ), 'text focus preserves enabled Prev' );
  TView->setCommands( $commands );
};

subtest 'keyboard navigation with an empty list' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
  );
  my $box = combo( 1 );
  $box->text( 'Custom' );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();
  my $key = TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbDown },
  );
  $dialog->handleEvent( $key );
  is( $box->text(), 'Custom', 'empty list leaves editable text unchanged' );
  is( $key->{what}, evKeyDown, 'empty list leaves Down unhandled' );
  is( $dialog->selectionMessages(), 0, 'empty list does not broadcast' );
};

subtest 'visible list selection' => sub {
  my $dialog = new_TDialog( new_TRect( 0, 0, 40, 15 ), 'Test' );
  my $box = combo( 1 );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $box->addItem( 'Alpha' );
  $box->addItem( 'Beta' );
  my $click = TEvent->new(
    what => evMouseDown,
    mouse => { where => new_TPoint( 3, 5 ), eventFlags => meDoubleClick },
  );
  $dialog->handleEvent( $click );
  is( $box->listIndex(), 1, 'click selects the visible second item' );
  is( $box->text(), 'Beta', 'visible selection updates editable text' );
  my $key = TEvent->new(
    what => evKeyDown, keyDown => { keyCode => ord 'a' },
  );
  $dialog->handleEvent( $key );
  is( $box->text(), 'Betaa', 'typing after list selection edits the input' );
  is( $box->listIndex(), -1, 'editing clears the list selection' );

  my $shortBox = new_VComboBox( new_TRect( 0, 0, 4, 4 ), 1 );
  $shortBox->addItem( 'Alpha' );
  $shortBox->listIndex( 0 );
  is( $shortBox->text(), 'Alpha', 'three-row embedded window accepts items' );
  my $shortWindow = $shortBox->firstThat(
    sub { $_[0]->isa( 'TUI::Visuals::Combo::Window' ) }
  );
  my $shortPopup = TUI::Visuals::Combo::Window->new(
    bounds => new_TRect( 0, 0, 4, 3 ), items => undef, focused => 0,
  );
  is_deeply( $shortWindow->getExtent(), $shortPopup->getExtent(),
    'embedded window and popup accept the same size' );
};

subtest 'Tab advances focus after mouse selection' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
  );
  my $box = combo( 1 );
  $box->addItem( 'Alpha' );
  $box->addItem( 'Beta' );
  my $next = new_TInputLine( new_TRect( 2, 10, 20, 11 ), 20 );
  $dialog->insert( $box );
  $dialog->insert( $next );
  $dialog->setState( sfSelected, 1 );
  $dialog->pendingEvents( [
    TEvent->new(
      what => evMouseUp, mouse => { where => new_TPoint( 3, 5 ) },
    ),
  ] );

  my $click = TEvent->new(
    what => evMouseDown, mouse => { where => [3, 5] },
  );
  $dialog->handleEvent( $click );
  is( $box->listIndex(), 1, 'mouse click selects a visible-list entry' );

  my $tab = TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbTab },
  );
  $dialog->handleEvent( $tab );
  ok( $next->getState( sfSelected ), 'Tab focuses the next dialog control' );

  my $shiftTab = TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbShiftTab },
  );
  $dialog->handleEvent( $shiftTab );
  ok( $box->getState( sfSelected ), 'Shift-Tab returns to the combo box' );
  $shiftTab = TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbShiftTab },
  );
  $dialog->handleEvent( $shiftTab );
  ok( $next->getState( sfSelected ),
    'Shift-Tab leaves the embedded list window' );
};

subtest 'visible list selected state' => sub {
  my $box = combo( 1 );
  my $window = $box->firstThat(
    sub { $_[0]->isa( 'TUI::Visuals::Combo::Window' ) }
  );
  my $viewer = $window->viewer();
  $box->addItem( 'Alpha' );
  $box->addItem( 'Beta' );
  ok( !$viewer->isSelected( 0 ), 'focused item is not initially selected' );
  $box->listIndex( 1 );
  ok( $viewer->isSelected( 1 ), 'selected item is marked' );
  $box->addItem( 'Earlier', 0 );
  ok( $viewer->isSelected( 2 ), 'selection follows inserted item' );
  $box->removeItem( 0 );
  ok( $viewer->isSelected( 1 ), 'selection follows removed item' );
  $box->text( 'Custom' );
  ok( !$viewer->isSelected( 1 ), 'editing clears the visual selection' );
};

subtest 'visible list in a modal dialog' => sub {
  for my $restored ( 0, 1 ) {
    my $dialog = new_TDialog( new_TRect( 0, 0, 40, 15 ), 'Test' );
    my $box = combo( 1 );
    $box->addItem( 'Alpha' );
    $box->addItem( 'Beta' );
    $box = thaw( freeze( $box ) ) if $restored;
    $dialog->insert( $box );
    $dialog->setState( sfModal, 1 );
    $dialog->setState( sfSelected, 1 );

    my $click = TEvent->new(
      what => evMouseDown,
      mouse => { where => new_TPoint( 3, 5 ), eventFlags => meDoubleClick },
    );
    $dialog->handleEvent( $click );
    is( $box->listIndex(), 1, 'visible list selects the clicked item' );
    is( $dialog->endState(), 0, 'list click does not close the dialog' );

    for my $keyCode ( kbEnter, kbEsc ) {
      my $key = TEvent->new( 
        what => evKeyDown, keyDown => { keyCode => $keyCode },
      );
      $dialog->handleEvent( $key );
      is(
        $dialog->endState(), 
        0,
        'visible list does not directly terminate the dialog on Enter or Esc'
      );
    }
  }
};

subtest 'restored list returns to input' => sub {
  my $box = combo( 1 );
  $box->addItem( 'Alpha' );
  $box->addItem( 'Beta' );
  $box->listIndex( 1 );
  my $restored = thaw( freeze( $box ) );
  $restored->removeItem( 0 );
  my $dialog = new_TDialog( new_TRect( 0, 0, 40, 15 ), 'Test' );
  $dialog->insert( $restored );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $restored->select();
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbDown },
  ) );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => ord 'X' },
  ) );
  is( $restored->text(), 'BetaX', 'restored list returns to text editing' );
  is( $restored->listIndex(), -1, 'restored input clears list selection' );
};

done_testing();
