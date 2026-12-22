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
  use_ok 'TUI::Dialogs::Button';
  use_ok 'TUI::Dialogs::Const', qw( bfNormal );
  use_ok 'TUI::Dialogs::Dialog';
  use_ok 'TUI::Drivers::Const', qw(
    evKeyDown evMouseDown meDoubleClick kbBack kbDown kbEnd kbEsc kbF4
  );
  use_ok 'TUI::Drivers::Event';
  use_ok 'TUI::Views::Const', qw( cmCancel sfFocused sfSelected );
  use_ok 'TUI::Visuals';
  use_ok 'Local::ComboDialog';
}

use Storable qw( freeze thaw );

sub combo {
  my ( $style ) = @_;
  return new_VComboBox( new_TRect( 2, 2, 22, 7 ), $style );
}

subtest 'list insertion and removal' => sub {
  my $box = combo( 0 );
  $box->addItem( 'pear' );
  $box->addItem( 'Apple' );
  is_deeply( [ map { $box->list( $_ ) } 0 .. $box->listCount() - 1 ],
    [ 'pear', 'Apple' ], 'unsorted items retain insertion order' );
  $box->addItem( 'banana', 1 );
  is( $box->list( 1 ), 'banana', 'explicit position inserts item' );
  $box->sorted( 1 );
  my $sorted = combo( 0 );
  $sorted->sorted( 1 );
  $sorted->addItem( 'pear' );
  $sorted->addItem( 'apple' );
  $sorted->addItem( 'Banana' );
  is_deeply( [ map { $sorted->list( $_ ) } 0 .. $sorted->listCount() - 1 ],
    [ 'apple', 'Banana', 'pear' ], 'sorted insertion ignores case' );
  $sorted->addItem( 'Zebra', 1 );
  is( $sorted->list( 1 ), 'Zebra', 'explicit position overrides sorting' );
  $box->listIndex( 1 );
  $box->removeItem( 0 );
  is( $box->listIndex(), 0, 'removing preceding item shifts selected index' );
  $box->removeItem( 0 );
  is( $box->listIndex(), -1, 'removing selected item clears selection' );
  is( $box->text(), 'banana', 'editable text survives removal' );
  SKIP: {
    skip 'Set EXTENDED_TESTING=1 to check assertions', 5
      unless $ENV{EXTENDED_TESTING};
    eval { $box->list( -1 ) };
    like( $@, qr/Assertion failed/, 'negative list index fails an assertion' );
    eval { $box->listIndex( -2 ) };
    like( $@, qr/Assertion failed/, 'invalid selection fails an assertion' );
    eval { $box->listIndex( $box->listCount() ) };
    like( $@, qr/Assertion failed/, 'selection past end fails an assertion' );
    eval { $box->addItem( 'invalid', $box->listCount() + 1 ) };
    like( $@, qr/Assertion failed/, 'invalid insertion fails an assertion' );
    eval { $box->removeItem( 20 ) };
    like( $@, qr/Assertion failed/, 'invalid removal fails an assertion' );
  }
};

subtest 'editable styles and selection' => sub {
  for my $style ( 0, 1 ) {
    my $box = combo( $style );
    $box->addItem( 'Alpha' );
    $box->listIndex( 0 );
    is( $box->text(), 'Alpha', "style $style shows selected item" );
    $box->selStart( 1 );
    $box->selLength( 3 );
    is( $box->selText(), 'lph', "style $style exposes selected text" );
    $box->selText( 'X' );
    is( $box->text(), 'AXa', "style $style replaces selected text" );
    is( $box->listIndex(), -1, "style $style clears selection on text edit" );
    $box->text( 'manual' );
    is( $box->text(), 'manual', "style $style accepts text assignment" );
    $box->listIndex( -1 );
    is( $box->listIndex(), -1, "style $style accepts index -1" );
    SKIP: {
      skip 'Set EXTENDED_TESTING=1 to check assertions', 2
        unless $ENV{EXTENDED_TESTING};
      eval { $box->selStart( -1 ) };
      like( $@, qr/Assertion failed/, 'invalid selection start fails' );
      eval { $box->selLength( -1 ) };
      like( $@, qr/Assertion failed/, 'invalid selection length fails' );
    }
  }
};

subtest 'user text changes are broadcast' => sub {
  for my $style ( COMBO_DROPDOWN, COMBO_SIMPLE, COMBO_DROPDOWNLIST ) {
    my $dialog = Local::ComboDialog->new(
      bounds => new_TRect( 0, 0, 40, 20 ), title => 'Test',
    );
    my $box = combo( $style );
    $box->addItem( $_ ) for ( 'Alpha', 'Beta', 'Beta' );
    $dialog->insert( $box );
    $dialog->setState( sfSelected, 1 );
    $dialog->setState( sfFocused, 1 );
    $box->listIndex( 0 );
    if ( $style != COMBO_DROPDOWNLIST ) {
      $box->text( 'Alpha' );
      $box->selStart( 0 );
      $box->selLength( 1 );
      $box->selText( 'Z' );
      $box->listIndex( 0 );
    }
    is_deeply( $dialog->comboMessages(), [],
      "style $style does not broadcast programmatic changes" );
    $box->select();
    $dialog->handleEvent( TEvent->new(
      what => evKeyDown, keyDown => { keyCode => kbDown },
    ) );
    my @expected = ( [ cmComboBoxSelectionChanged, refaddr( $box ) ] );
    push @expected, [ cmComboBoxTextChanged, refaddr( $box ) ]
      if $style != COMBO_DROPDOWNLIST;
    is_deeply( $dialog->comboMessages(), \@expected,
      "style $style broadcasts selection before an actual text change" );

    $dialog->handleEvent( TEvent->new(
      what => evKeyDown, keyDown => { keyCode => kbDown },
    ) );
    push @expected, [ cmComboBoxSelectionChanged, refaddr( $box ) ];
    is_deeply( $dialog->comboMessages(), \@expected,
      "style $style does not broadcast unchanged text" );

    if ( $style != COMBO_DROPDOWNLIST ) {
      $box->text( '' );
      $dialog->handleEvent( TEvent->new(
        what => evKeyDown, keyDown => { keyCode => kbBack },
      ) );
      is_deeply( $dialog->comboMessages(), \@expected,
        "style $style ignores an edit without a text change" );
      $dialog->handleEvent( TEvent->new(
        what => evKeyDown, keyDown => { keyCode => ord 'X' },
      ) );
      push @expected, [ cmComboBoxTextChanged, refaddr( $box ) ];
      is( $box->text(), 'X', "style $style accepts the user edit" );
      is_deeply( $dialog->comboMessages(), \@expected,
        "style $style broadcasts the user edit" );
    }
  }
};

subtest 'simple list click changes text' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
  );
  my $box = combo( COMBO_SIMPLE );
  $box->addItem( $_ ) for qw( Alpha Beta );
  $box->listIndex( 0 );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();
  $dialog->handleEvent( TEvent->new(
    what => evMouseDown,
    mouse => { where => new_TPoint( 3, 5 ), eventFlags => meDoubleClick },
  ) );
  is( $box->text(), 'Beta', 'the list click changes the text' );
  is_deeply( $dialog->comboMessages(), [
    [ cmComboBoxSelectionChanged, refaddr( $box ) ],
    [ cmComboBoxTextChanged, refaddr( $box ) ],
  ], 'the selection broadcast precedes the text broadcast' );
};

subtest 'list scroll position' => sub {
  for my $style ( COMBO_DROPDOWN, COMBO_SIMPLE, COMBO_DROPDOWNLIST ) {
    my $dialog = Local::ComboDialog->new(
      bounds => new_TRect( 0, 0, 40, 20 ), title => 'Test',
    );
    my $box = combo( $style );
    is( $box->topIndex(), -1, "style $style has no top item when empty" );
    is( $box->topIndex( 3 ), -1, "style $style ignores an empty-list set" );
    $box->addItem( "Item $_" ) for 0 .. 11;
    $box->listIndex( 0 );
    $dialog->insert( $box );
    $dialog->setState( sfSelected, 1 );
    $dialog->setState( sfFocused, 1 );
    $box->select();

    is( $box->topIndex( 3 ), 3, "style $style scrolls to the requested item" );
    is( $box->listIndex(), 0, "style $style keeps the selection" );
    is( $box->text(), 'Item 0', "style $style keeps the text" );
    is( $dialog->selectionMessages(), 0,
      "style $style does not broadcast a selection change" );
    my $lastTop = $style == COMBO_SIMPLE ? 10 : 4;
    is( $box->topIndex( 11 ), $lastTop,
      "style $style avoids empty rows at the end" );
    SKIP: {
      skip 'Set EXTENDED_TESTING=1 to check assertions', 2
        unless $ENV{EXTENDED_TESTING};
      eval { $box->topIndex( -1 ) };
      like( $@, qr/Assertion failed/, "style $style rejects negative index" );
      eval { $box->topIndex( 12 ) };
      like( $@, qr/Assertion failed/, "style $style rejects index past end" );
    }

    $box->topIndex( 3 );
    my $click = TEvent->new(
      what => evMouseDown,
      mouse => { where => new_TPoint( 3, 4 ), eventFlags => meDoubleClick },
    );
    if ( $style == COMBO_SIMPLE ) {
      $dialog->handleEvent( $click );
    }
    else {
      $dialog->pendingEvents( [ $click ] );
      $dialog->handleEvent( TEvent->new(
        what => evKeyDown, keyDown => { keyCode => kbF4 },
      ) );
    }
    is( $box->listIndex(), 3, "style $style shows item 3 in the first row" );
    is( $box->topIndex(), 3, "style $style retains its scroll position" );

    if ( $style != COMBO_SIMPLE ) {
      $dialog->pendingEvents( [
        TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEnd } ),
        TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } ),
      ] );
      $dialog->handleEvent( TEvent->new(
        what => evKeyDown, keyDown => { keyCode => kbF4 },
      ) );
      is( $box->topIndex(), 4, "style $style retains popup navigation" );
    }

    $box->listIndex( -1 );
    $box->removeItem( $box->listCount() - 1 ) while $box->listCount() > 2;
    is( $box->topIndex(), 0, "style $style clamps after removing items" );
    $box->removeItem( 0 ) while $box->listCount();
    is( $box->topIndex(), -1, "style $style reports an empty list" );
  }
};

subtest 'text selection follows dialog focus' => sub {
  for my $style ( 0, 1 ) {
    my $dialog = new_TDialog( new_TRect( 0, 0, 40, 15 ), 'Test' );
    my $box = combo( $style );
    $box->addItem( 'Alpha' );
    $box->listIndex( 0 );
    my $cancel = new_TButton(
      new_TRect( 25, 10, 37, 12 ), 'Cancel', cmCancel, bfNormal,
    );
    $dialog->insert( $box );
    $dialog->insert( $cancel );
    $dialog->setState( sfSelected, 1 );
    $dialog->setState( sfFocused, 1 );

    $cancel->select();
    $box->select();
    is( $box->selText(), 'Alpha', "style $style selects text on entry" );
    $cancel->select();
    is( $box->selLength(), 0, "style $style clears text selection on exit" );
    is( $box->listIndex(), 0, "style $style retains its list selection" );
    $box->select();
    is( $box->selText(), 'Alpha', "style $style selects text on reentry" );
  }
};

subtest 'unselected combos on dialog activation' => sub {
  my $dialog = new_TDialog( new_TRect( 0, 0, 40, 15 ), 'Test' );
  my $first = new_VComboBox( new_TRect( 2, 1, 22, 2 ), 0 );
  my $second = new_VComboBox( new_TRect( 2, 3, 22, 8 ), 1 );
  for my $box ( $first, $second ) {
    $box->addItem( 'Alpha' );
    $box->listIndex( 0 );
    $dialog->insert( $box );
  }
  my $cancel = new_TButton(
    new_TRect( 25, 10, 37, 12 ), 'Cancel', cmCancel, bfNormal,
  );
  $dialog->insert( $cancel );
  $cancel->select();
  $dialog->setState( sfSelected, 1 );
  is( $first->selLength(), 0, 'unselected style 0 has no marked text' );
  is( $second->selLength(), 0, 'unselected style 1 has no marked text' );
  $dialog->setState( sfSelected, 0 );
  $dialog->setState( sfSelected, 1 );
  is( $first->selLength(), 0, 'style 0 stays unmarked on reactivation' );
  is( $second->selLength(), 0, 'style 1 stays unmarked on reactivation' );
};

subtest 'keyboard editing' => sub {
  for my $style ( 0, 1 ) {
    my $dialog = new_TDialog( new_TRect( 0, 0, 40, 15 ), 'Test' );
    my $box = combo( $style );
    $dialog->insert( $box );
    $dialog->setState( sfSelected, 1 );
    $box->addItem( 'Alpha' );
    $box->listIndex( 0 );
    $box->select();
    my $key = TEvent->new(
      what => evKeyDown, keyDown => { keyCode => ord 'x' },
    );
    $dialog->handleEvent( $key );
    isnt( $box->text(), 'Alpha', "style $style receives keyboard input" );
    is( $box->listIndex(), -1, "style $style deselects on keyboard input" );
  }
};

subtest 'persistence' => sub {
  for my $style ( 0, 1, 2 ) {
    my $box = combo( $style );
    $box->addItem( 'Alpha' );
    $box->addItem( 'Beta' );
    $box->listIndex( 1 );
    my $restored = thaw( freeze( $box ) );
    is( $restored->style(), $style, "style $style survives round trip" );
    is( $restored->text(), 'Beta', "style $style preserves displayed text" );
    is( $restored->listIndex(), 1, "style $style preserves selected index" );
    $restored->removeItem( 0 );
    is(
      $restored->listIndex(), 
      0, 
      "style $style remains usable after restore"
    );
  }
};

subtest 'popup position is not serialized' => sub {
  for my $style ( COMBO_DROPDOWN, COMBO_DROPDOWNLIST ) {
    my $box = combo( $style );
    $box->addItem( "Item $_" ) for 0 .. 11;
    $box->listIndex( 11 );
    $box->topIndex( 0 );
    my $restored = thaw( freeze( $box ) );
    is( $restored->listIndex(), 11, "style $style restores the selection" );
    is( $restored->topIndex(), 4,
      "style $style derives the initial position from the selection" );
  }
};

done_testing();
