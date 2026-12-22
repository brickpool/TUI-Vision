use strict;
use warnings;

use Test::More;
use FindBin;
use File::Spec;
use lib File::Spec->catdir( $FindBin::Bin, 'lib' );

BEGIN {
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Drivers::Const', qw( evKeyDown kbDown kbEsc kbF4 );
  use_ok 'TUI::Drivers::Event';
  use_ok 'TUI::Views::Const', qw( sfFocused sfSelected );
  use_ok 'TUI::Visuals';
  use_ok 'TUI::Visuals::Combo::ListDown::Window';
  use_ok 'Local::ComboDialog';
}

subtest 'list-only popup searches for leading spaces' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
  );
  my $box = new_VComboBox( new_TRect( 2, 2, 22, 7 ), 2 );
  $box->addItem( $_ ) for ( ' One', ' Two', 'Alpha' );
  $box->listIndex( 2 );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();
  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => ord ' ' } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => ord ' ' } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } ),
  ] );

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  is( $box->listIndex(), 1, 'space cycles to the next leading-space entry' );
  is( $box->text(), ' Two', 'the matching entry is displayed' );
  is( $dialog->selectionMessages(), 2, 'both matches are broadcast' );
  is( scalar @{ $dialog->pendingEvents() }, 0, 'space leaves the popup open' );
};

subtest 'unmatched space leaves the list-only popup open' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
  );
  my $box = new_VComboBox( new_TRect( 2, 2, 22, 7 ), 2 );
  $box->addItem( $_ ) for qw( Alpha Beta );
  $box->listIndex( 0 );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();
  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => ord ' ' } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbDown } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } ),
  ] );

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  is( $box->listIndex(), 1, 'Down still navigates after an unmatched space' );
  is( $dialog->selectionMessages(), 1, 'only the Down selection broadcasts' );
  is( $dialog->textMessages(), 0, 'list-only popup sends no text broadcast' );
  is( scalar @{ $dialog->pendingEvents() }, 0, 'space leaves the popup open' );
};

subtest 'unselected popup search' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 15 ), title => 'Test',
  );
  my $box = new_VComboBox( new_TRect( 2, 2, 22, 7 ), 2 );
  $box->addItem( $_ ) for qw( Alpha Beta );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();
  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => ord 'z' } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } ),
  ] );

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  is( $box->listIndex(), -1, 'an unmatched character leaves no selection' );
  is( $dialog->selectionMessages(), 0, 'no match does not broadcast' );
  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => ord 'a' } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } ),
  ] );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  is( $box->listIndex(), 0, 'a matching character selects the marked item' );
  is( $dialog->selectionMessages(), 1, 'the selection is broadcast' );
};

done_testing();
