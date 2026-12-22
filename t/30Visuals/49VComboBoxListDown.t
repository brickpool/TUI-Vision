use strict;
use warnings;

use Test::More;
use FindBin;
use File::Spec;
use lib File::Spec->catdir( $FindBin::Bin, 'lib' );

BEGIN {
  use_ok 'TUI::Objects::Point';
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Dialogs::InputLine';
  use_ok 'TUI::Drivers::Const', qw(
    evKeyDown evMouseDown meDoubleClick :kbXXXX
  );
  use_ok 'TUI::Drivers::Event';
  use_ok 'TUI::Views::Const', qw( cmCancel cmDefault sfFocused sfSelected );
  use_ok 'TUI::Visuals';
  use_ok 'Local::ComboDialog';
}

sub combo {
  my ( $style ) = @_;
  return new_VComboBox( new_TRect( 2, 2, 22, 7 ), $style );
}

subtest 'dropdown list is not editable' => sub {
  my $box = combo( COMBO_DROPDOWNLIST );
  $box->addItem( 'Alpha' );
  $box->listIndex( 0 );
  is( $box->text(), 'Alpha', 'selection sets displayed text' );
  SKIP: {
    skip 'Set EXTENDED_TESTING=1 to check assertions', 1
      unless $ENV{EXTENDED_TESTING};
    eval { $box->text( 'Other' ) };
    like( $@, qr/Assertion failed/, 'text assignment fails an assertion' );
  }
  $box->removeItem( 0 );
  is( $box->listIndex(), -1, 'removal clears selected index' );
  is( $box->text(), '', 'removal clears list-only text' );
  $box->listIndex( -1 );
  is( $box->listIndex(), -1, 'index -1 is accepted for an empty list' );
};

subtest 'list-only text selection properties' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
  );
  my $box = combo( COMBO_DROPDOWNLIST );
  is( $box->selStart(), 0, 'start is zero without a selection' );
  is( $box->selLength(), 0, 'length is zero without a selection' );
  is( $box->selText(), '', 'selected text is empty without a selection' );

  $box->addItem( 'Alpha' );
  $box->listIndex( 0 );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();
  ok( $box->getState( sfFocused ), 'combo has focus' );
  is( $box->selStart( 2 ), 0, 'setting start is ignored' );
  is( $box->selStart(), 0, 'start remains zero' );
  is( $box->selLength( 3 ), 0, 'setting length is ignored' );
  is( $box->selLength(), 0, 'length remains zero' );
  is( $box->selText(), '', 'selected text remains empty with focus' );
  is( $box->text(), 'Alpha', 'displayed text is unchanged' );
  is( $box->listIndex(), 0, 'list selection is unchanged' );
  is( $box->selText( 'Other' ), '', 'replacing selected text is ignored' );
  is( $box->text(), 'Alpha', 'replacement leaves displayed text unchanged' );
};

subtest 'dropdown selection' => sub {
  my $style = 2;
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

subtest 'closed list navigation' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 20 ), title => 'Test',
  );
  my $box = combo( 2 );
  $box->addItem( "Item $_" ) for 0 .. 11;
  $box->listIndex( 1 );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();
  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } ),
  ] );

  for my $step (
    [ kbLeft,  0,  'Left selects the previous entry' ],
    [ kbRight, 1,  'Right selects the next entry' ],
    [ kbEnd,   11, 'End selects the last entry' ],
    [ kbHome,  0,  'Home selects the first entry' ],
    [ kbDown,  1,  'Down selects the next entry' ],
    [ kbPgDn,  9,  'Page Down advances eight entries' ],
    [ kbPgUp,  1,  'Page Up returns eight entries' ],
    [ kbUp,    0,  'Up selects the previous entry' ],
  ) {
    $dialog->handleEvent( TEvent->new(
      what => evKeyDown, keyDown => { keyCode => $step->[0] },
    ) );
    is( $box->listIndex(), $step->[1], $step->[2] );
    is( $box->text(), "Item $step->[1]", 'selection updates displayed text' );
  }
  is( scalar @{ $dialog->pendingEvents() }, 1,
    'navigation leaves popup closed' );
  is( $dialog->selectionMessages(), 8, 'each selection is broadcast' );
  $box->listIndex( -1 );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbRight },
  ) );
  is( $box->listIndex(), 0,
    'Right starts at the first entry without selection' );
};

subtest 'closed list searches by initial character' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
  );
  my $box = combo( 2 );
  $box->addItem( $_ ) for ( 'Alpha', 'Beta', 'apricot', '1st' );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();

  for my $step (
    [ 'a', 0, 'search starts at the first entry' ],
    [ 'A', 2, 'search ignores case and finds the next entry' ],
    [ 'a', 0, 'search wraps around' ],
    [ '1', 3, 'digits search by initial character' ],
    [ 'z', 3, 'no match leaves the selection unchanged' ],
  ) {
    $dialog->handleEvent( TEvent->new(
      what => evKeyDown, keyDown => { keyCode => ord $step->[0] },
    ) );
    is( $box->listIndex(), $step->[1], $step->[2] );
    is( $box->text(), $box->list( $step->[1] ), 'display follows selection' );
  }
  is( $dialog->selectionMessages(), 4, 'only matches broadcast a selection' );

  for my $keyCode ( kbBack, kbDel ) {
    $dialog->handleEvent( TEvent->new(
      what => evKeyDown, keyDown => { keyCode => $keyCode },
    ) );
    is( $box->listIndex(), 3, 'editing key leaves the selection unchanged' );
  }
  is( $dialog->selectionMessages(), 4, 'editing keys do not broadcast' );
};

subtest 'popup toggles' => sub {
  for my $case (
    [ kbF4,   0 ],
    [ kbUp,   kbAltShift ],
    [ kbDown, kbAltShift ],
  ) {
    my $dialog = Local::ComboDialog->new(
      bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
    );
    my $box = combo( 2 );
    $box->addItem( 'Alpha' );
    $box->listIndex( 0 );
    $dialog->insert( $box );
    $dialog->setState( sfSelected, 1 );
    $dialog->setState( sfFocused, 1 );
    $box->select();
    $dialog->pendingEvents( [
      TEvent->new(
        what => evKeyDown,
        keyDown => { keyCode => $case->[0], controlKeyState => $case->[1] },
      ),
    ] );

    $dialog->handleEvent( TEvent->new(
      what => evKeyDown,
      keyDown => { keyCode => $case->[0], controlKeyState => $case->[1] },
    ) );
    is( scalar @{ $dialog->pendingEvents() }, 0, 'toggle opens and closes' );
    is( $box->listIndex(), 0, 'toggling preserves the selection' );
    is( $dialog->selectionMessages(), 0, 'toggling does not broadcast' );
  }
};

subtest 'popup navigation updates the selection live' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
  );
  my $box = combo( 2 );
  $box->addItem( $_ ) for qw( Alpha Beta Gamma );
  $box->listIndex( 0 );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();
  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbRight } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEnd } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } ),
  ] );

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => ord ' ' },
  ) );
  is( $box->listIndex(), 2, 'Escape keeps the last live selection' );
  is( $box->text(), 'Gamma', 'End selects the last entry' );
  is( $dialog->selectionMessages(), 2, 'both selections are broadcast' );
  is( scalar @{ $dialog->pendingEvents() }, 0, 'space opened the popup' );
};

subtest 'popup searches by initial character' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
  );
  my $box = combo( 2 );
  $box->addItem( $_ ) for ( 'Alpha', 'apricot', 'Beta', '1st' );
  $box->listIndex( 0 );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();
  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => ord 'a' } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => ord 'A' } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => ord '1' } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => ord 'z' } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbBack } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbDel } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbLeft } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } ),
  ] );

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  is( $box->listIndex(), 2, 'Left selects the entry before the digit match' );
  is( $box->text(), 'Beta', 'the last live selection is displayed' );
  is( $dialog->selectionMessages(), 4, 'only changed selections broadcast' );
  is( scalar @{ $dialog->pendingEvents() }, 0,
    'unmatched and editing keys leave the popup open' );
};

subtest 'Home and End span the full popup list' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 20 ), title => 'Test',
  );
  my $box = combo( 2 );
  $box->addItem( "Item $_" ) for 0 .. 11;
  $box->listIndex( 3 );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();
  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEnd } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } ),
  ] );

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  is( $box->listIndex(), 11, 'End selects the last entry' );
  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbHome } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } ),
  ] );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  is( $box->listIndex(), 0, 'Home selects the first entry' );
};

subtest 'page navigation in the popup' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 20 ), title => 'Test',
  );
  my $box = combo( 2 );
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
  is( $box->listIndex(), 9, 'Page Down advances eight entries' );
  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbPgUp } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } ),
  ] );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  is( $box->listIndex(), 1, 'Page Up returns eight entries' );
};

subtest 'Tab leaves an open dropdown' => sub {
  for my $keyCode ( kbTab, kbShiftTab ) {
    my $dialog = Local::ComboDialog->new(
      bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
    );
    my $box = combo( 2 );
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
    my $event = TEvent->new();
    $dialog->getEvent( $event );
    $dialog->handleEvent( $event );
    ok( $next->getState( sfFocused ), 'Tab moves to the other control' );
  }
};

subtest 'Enter and Escape reach the closed dialog' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
  );
  my $box = combo( 2 );
  $box->addItem( 'Alpha' );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbEnter },
  ) );
  is( $dialog->pendingEvents()->[0]{message}{command}, cmDefault,
    'Enter reaches the dialog' );
  $dialog->pendingEvents( [] );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbEsc },
  ) );
  is( $dialog->pendingEvents()->[0]{message}{command}, cmCancel,
    'Escape reaches the dialog' );
};

subtest 'mouse selection and cancellation' => sub {
  my $style = 2;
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
  is( $dialog->textMessages(), 0, 'list-only selection sends no text event' );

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
