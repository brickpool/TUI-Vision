use strict;
use warnings;

use Test::More;
use FindBin;
use File::Spec;
use lib File::Spec->catdir( $FindBin::Bin, 'lib' );
use Scalar::Util qw( refaddr );

BEGIN {
  use_ok 'TUI::Objects::Point';
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Dialogs::Dialog';
  use_ok 'TUI::Dialogs::InputLine';
  use_ok 'TUI::Drivers::Const', qw(
    evKeyDown evMouseDown meDoubleClick :kbXXXX
  );
  use_ok 'TUI::Drivers::Event';
  use_ok 'TUI::Views::Const', qw(
    cmCancel cmDefault sfFocused sfModal sfSelected
  );
  use_ok 'TUI::Views::Group';
  use_ok 'TUI::Visuals';
  use_ok 'TUI::Visuals::Combo::DropDown::Window';
  use_ok 'Local::ComboDialog';
}

sub combo {
  my ( $style ) = @_;
  return new_VComboBox( new_TRect( 2, 2, 22, 7 ), $style );
}

sub dispatchPending {
  my ( $dialog ) = @_;
  my $event = TEvent->new();
  $dialog->getEvent( $event );
  $dialog->handleEvent( $event );
}

subtest 'popup toggle closes the window' => sub {
  for my $case (
    [ kbF4,   0 ],
    [ kbUp,   kbAltShift ],
    [ kbDown, kbAltShift ],
  ) {
    my $window = TUI::Visuals::Combo::DropDown::Window->new(
      bounds => new_TRect( 0, 0, 20, 6 ), items => undef, focused => 0,
    );
    $window->setState( sfModal, 1 );
    my $key = TEvent->new(
      what => evKeyDown,
      keyDown => { keyCode => $case->[0], controlKeyState => $case->[1] },
    );
    $window->handleEvent( $key );
    is( $window->endState(), cmCancel, 'toggle closes the modal popup' );
  }
};

subtest 'dropdown selection' => sub {
  my $style = 0;
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
  );
  my $box = combo( $style );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $box->addItem( 'Alpha' );
  $box->addItem( 'Beta' );
  $box->listIndex( 0 );
  $box->select();
  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbDown } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEnter } ),
  ] );
  my $open = TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  );
  $dialog->handleEvent( $open );
  is( $box->listIndex(), 1, "style $style applies popup selection" );
  is( $box->text(), 'Beta', "style $style displays popup selection" );
  is( $dialog->selectionMessages(), 1,
    "style $style broadcasts popup selection" );
};

subtest 'popup navigation is applied before Escape' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 20 ), title => 'Test',
  );
  my $box = combo( 0 );
  $box->addItem( $_ ) for qw( A B C D );
  $box->text( 'Custom' );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();

  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } ),
  ] );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  is( $box->text(), 'Custom', 'opening and Escape preserve manual text' );
  is( $box->listIndex(), -1, 'opening does not select the marked entry' );
  is( $dialog->selectionMessages(), 0, 'opening does not broadcast selection' );

  $box->listIndex( 0 );
  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbDown } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEnd } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } ),
  ] );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  is( $box->listIndex(), 3, 'Escape keeps the last live selection' );
  is( $box->text(), 'D', 'End selects the last entry' );
  is( $dialog->selectionMessages(), 2, 'both live selections are broadcast' );

  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbHome } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbF4 } ),
  ] );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  is( $box->listIndex(), 0, 'Home selects the first entry' );
  is( $box->text(), 'A', 'F4 closes with the live selection' );
};

subtest 'popup text change broadcasts' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
  );
  my $box = combo( COMBO_DROPDOWN );
  $box->addItem( $_ ) for ( 'Alpha', 'Beta', 'Beta' );
  $box->listIndex( 0 );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();
  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbDown } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbDown } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } ),
  ] );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  is( $box->text(), 'Beta', 'popup navigation updates the text' );
  is_deeply( $dialog->comboMessages(), [
    [ cmComboBoxSelectionChanged, refaddr( $box ) ],
    [ cmComboBoxTextChanged, refaddr( $box ) ],
    [ cmComboBoxSelectionChanged, refaddr( $box ) ],
  ], 'only a changed text broadcasts after the selection' );

  $dialog->comboMessages( [] );
  $box->listIndex( 0 );
  $dialog->pendingEvents( [
    TEvent->new(
      what => evMouseDown,
      mouse => { where => new_TPoint( 3, 5 ), eventFlags => meDoubleClick },
    ),
  ] );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  is( $box->text(), 'Beta', 'popup mouse selection updates the text' );
  is_deeply( $dialog->comboMessages(), [
    [ cmComboBoxSelectionChanged, refaddr( $box ) ],
    [ cmComboBoxTextChanged, refaddr( $box ) ],
  ], 'mouse selection broadcasts selection before text' );

  $dialog->comboMessages( [] );
  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => ord 'X' } ),
  ] );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  is_deeply( $dialog->comboMessages(), [], 'closing alone does not broadcast' );
  dispatchPending( $dialog );
  is_deeply( $dialog->comboMessages(), [
    [ cmComboBoxTextChanged, refaddr( $box ) ],
  ], 'the deferred edit broadcasts the changed text once' );
};

subtest 'typing closes the popup and edits the input' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
  );
  my $box = combo( 0 );
  $box->addItem( 'Alpha' );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();
  $box->text( 'abc' );
  $box->selStart( 1 );
  $box->selLength( 0 );
  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => ord 'X' } ),
  ] );

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  dispatchPending( $dialog );
  is( $box->text(), 'aXbc', 'the key is applied at the text cursor' );
  is( $box->listIndex(), -1, 'typing leaves no list selection' );
};

subtest 'Alt arrows toggle the popup' => sub {
  for my $keyCode ( kbUp, kbDown ) {
    my $dialog = Local::ComboDialog->new(
      bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
    );
    my $box = combo( 0 );
    $box->addItem( 'Alpha' );
    $box->text( 'Custom' );
    $dialog->insert( $box );
    $dialog->setState( sfSelected, 1 );
    $dialog->setState( sfFocused, 1 );
    $box->select();
    $dialog->pendingEvents( [
      TEvent->new(
        what => evKeyDown,
        keyDown => { keyCode => $keyCode, controlKeyState => kbAltShift },
      ),
    ] );

    $dialog->handleEvent( TEvent->new(
      what => evKeyDown,
      keyDown => { keyCode => $keyCode, controlKeyState => kbAltShift },
    ) );
    is( scalar @{ $dialog->pendingEvents() }, 0, 'Alt arrow closes the popup' );
    is( $box->text(), 'Custom', 'toggling preserves the input text' );
    is( $box->listIndex(), -1, 'toggling does not select the marked entry' );
  }
};

subtest 'page navigation in the popup' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 20 ), title => 'Test',
  );
  my $box = combo( 0 );
  $box->addItem( "Item $_" ) for 0 .. 11;
  $box->listIndex( 1 );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();
  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbPgDn } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } ),
  ] );

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  is( $box->listIndex(), 9, 'Page Down advances by eight visible rows' );
  is( $box->text(), 'Item 9', 'the page selection updates the text' );
  is( $dialog->selectionMessages(), 1, 'the page selection is broadcast' );

  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbPgUp } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } ),
  ] );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  is( $box->listIndex(), 1, 'Page Up returns by eight visible rows' );

  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEnd } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } ),
  ] );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  is( $box->listIndex(), 11, 'End selects the last entry in the list' );

  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbHome } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } ),
  ] );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  is( $box->listIndex(), 0, 'Home selects the first entry in the list' );
};

subtest 'editing and cursor keys close the popup' => sub {
  for my $case (
    [ kbLeft,  'Alpha', 1, 0, 'Left' ],
    [ kbRight, 'Alpha', 3, 0, 'Right' ],
    [ kbBack,  'Apha',  1, -1, 'Backspace' ],
    [ kbDel,   'Alha',  2, -1, 'Delete' ],
  ) {
    my ( $keyCode, $text, $position, $index, $name ) = @$case;
    my $dialog = Local::ComboDialog->new(
      bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
    );
    my $box = combo( 0 );
    $box->addItem( 'Alpha' );
    $box->listIndex( 0 );
    $dialog->insert( $box );
    $dialog->setState( sfSelected, 1 );
    $dialog->setState( sfFocused, 1 );
    $box->select();
    $box->selStart( 2 );
    $box->selLength( 0 );
    $dialog->pendingEvents( [
      TEvent->new( what => evKeyDown, keyDown => { keyCode => $keyCode } ),
    ] );

    $dialog->handleEvent( TEvent->new(
      what => evKeyDown, keyDown => { keyCode => kbF4 },
    ) );
    dispatchPending( $dialog );
    is( $box->text(), $text, "$name is applied to the input" );
    is( $box->selStart(), $position, "$name leaves the expected cursor" );
    is( $box->listIndex(), $index, "$name preserves or clears the index" );
  }
};

subtest 'Tab leaves an open dropdown' => sub {
  for my $keyCode ( kbTab, kbShiftTab ) {
    my $dialog = Local::ComboDialog->new(
      bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
    );
    my $box = combo( 0 );
    $box->addItem( 'Alpha' );
    my $next = new_TInputLine( new_TRect( 2, 10, 20, 11 ), 20 );
    $dialog->insert( $box );
    $dialog->insert( $next );
    $dialog->setState( sfSelected, 1 );
    $dialog->setState( sfFocused, 1 );
    $box->select();
    $dialog->pendingEvents( [
      TEvent->new( what => evKeyDown, keyDown => { keyCode => $keyCode } ),
    ] );

    $dialog->handleEvent( TEvent->new(
      what => evKeyDown, keyDown => { keyCode => kbF4 },
    ) );
    dispatchPending( $dialog );
    ok( $next->getState( sfFocused ), 'Tab moves to the other control' );
  }
};

subtest 'Tab leaves a dropdown inside a group' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
  );
  my $group = new_TGroup( new_TRect( 0, 0, 24, 9 ) );
  my $box = combo( 0 );
  $box->addItem( 'Alpha' );
  my $next = new_TInputLine( new_TRect( 2, 10, 20, 11 ), 20 );
  $group->insert( $box );
  $dialog->insert( $group );
  $dialog->insert( $next );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $group->select();
  $box->select();
  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbTab } ),
  ] );

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  dispatchPending( $dialog );
  ok( $next->getState( sfFocused ), 'Tab reaches the enclosing dialog' );
};

subtest 'Enter and Escape reach the dialog only when closed' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
  );
  my $box = combo( 0 );
  $box->addItem( 'Alpha' );
  $box->text( 'Custom' );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();
  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEnter } ),
  ] );

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  is( $box->listIndex(), 0, 'Enter accepts the marked entry' );
  is( $box->text(), 'Alpha', 'Enter updates the input text' );
  is( $dialog->selectionMessages(), 1, 'Enter broadcasts the selection' );
  is( scalar @{ $dialog->pendingEvents() }, 0, 'Enter is not sent to dialog' );

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbEnter },
  ) );
  is( $dialog->pendingEvents()->[0]{message}{command}, cmDefault,
    'Enter with popup closed reaches the dialog' );
  $dialog->pendingEvents( [] );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbEsc },
  ) );
  is( $dialog->pendingEvents()->[0]{message}{command}, cmCancel,
    'Escape with popup closed reaches the dialog' );
};

subtest 'mouse selection and cancellation' => sub {
  my $style = 0;
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
  );
  my $box = combo( $style );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $box->addItem( 'Alpha' );
  $box->addItem( 'Beta' );
  $box->listIndex( 0 );
  $dialog->pendingEvents( [
    TEvent->new(
      what => evMouseDown,
      mouse => { where => new_TPoint( 3, 5 ), eventFlags => meDoubleClick },
    ),
  ] );
  my $open = TEvent->new(
    what => evMouseDown, mouse => { where => new_TPoint( 20, 2 ) },
  );
  $dialog->handleEvent( $open );
  is( $box->listIndex(), 1, "style $style accepts double-click" );
  is( $dialog->selectionMessages(), 1, 'accepted selection is broadcast' );

  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } ),
  ] );
  $open = TEvent->new(
    what => evMouseDown, mouse => { where => new_TPoint( 20, 2 ) },
  );
  $dialog->handleEvent( $open );
  is( $box->listIndex(), 1, "style $style preserves selection after Escape" );
  is( $dialog->selectionMessages(), 1, 'cancel does not broadcast' );
};

done_testing();
