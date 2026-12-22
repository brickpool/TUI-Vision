use strict;
use warnings;

use Test::More;
use FindBin;
use File::Spec;
use lib File::Spec->catdir( $FindBin::Bin, 'lib' );

BEGIN {
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Dialogs::Button';
  use_ok 'TUI::Dialogs::Const', qw( bfNormal );
  use_ok 'TUI::Dialogs::Dialog';
  use_ok 'TUI::Drivers::Const', qw( evKeyDown :kbXXXX );
  use_ok 'TUI::Drivers::Event';
  use_ok 'TUI::Views::Const', qw( cmCancel sfFocused sfSelected );
  use_ok 'TUI::Views::Group';
  use_ok 'TUI::Visuals';
  use_ok 'Local::ComboDialog';
}

sub combo {
  my ( $style ) = @_;
  return new_VComboBox( new_TRect( 2, 2, 22, 7 ), $style );
}

subtest 'focus through an enclosing group' => sub {
  my $dialog = new_TDialog( new_TRect( 0, 0, 40, 15 ), 'Test' );
  my $group = new_TGroup( new_TRect( 0, 0, 24, 9 ) );
  my $box = combo( COMBO_DROPDOWN );
  $box->addItem( 'Alpha' );
  $box->listIndex( 0 );
  $group->insert( $box );
  $dialog->insert( $group );
  my $cancel = new_TButton(
    new_TRect( 25, 10, 37, 12 ), 'Cancel', cmCancel, bfNormal,
  );
  $dialog->insert( $cancel );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $cancel->select();
  $group->select();
  is( $box->selText(), 'Alpha', 'entering the group selects the text' );
  $cancel->select();
  is( $box->selLength(), 0, 'leaving the group clears the text selection' );
};

subtest 'closed list navigation' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 20 ), title => 'Test',
  );
  my $box = combo( 0 );
  $box->addItem( "Item $_" ) for 0 .. 11;
  $box->listIndex( 0 );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();
  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } ),
  ] );

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbDown },
  ) );
  is( $box->listIndex(), 1, 'Down selects the next entry' );
  is( $box->text(), 'Item 1', 'Down updates the text' );
  is( scalar @{ $dialog->pendingEvents() }, 1, 'Down leaves the popup closed' );
  is( $dialog->selectionMessages(), 1, 'the selection is broadcast' );

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbPgDn },
  ) );
  is( $box->listIndex(), 9, 'Page Down advances by eight visible rows' );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbPgUp },
  ) );
  is( $box->listIndex(), 1, 'Page Up returns by eight visible rows' );

  $box->text( 'Item 4' );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbDown },
  ) );
  is( $box->listIndex(), 0, 'Down starts at zero after manual text' );
  is( $box->text(), 'Item 0', 'the first entry replaces the manual text' );

  $box->listIndex( 1 );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbUp },
  ) );
  is( $box->listIndex(), 0, 'Up selects the previous entry' );
  $box->text( 'Custom' );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbPgDn },
  ) );
  is( $box->listIndex(), 0, 'Page Down starts at zero without a selection' );
  $box->text( 'Custom' );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbPgUp },
  ) );
  is( $box->listIndex(), 0, 'Page Up starts at zero without a selection' );
};

subtest 'closed popup uses text editing keys' => sub {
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

  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbHome },
  ) );
  is( $box->selStart(), 0, 'Home moves to the start of the input' );
  is( $box->listIndex(), 0, 'Home preserves the list selection' );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbEnd },
  ) );
  is( $box->selStart(), 5, 'End moves to the end of the input' );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbBack },
  ) );
  is( $box->text(), 'Alph', 'Backspace edits the input' );
  is( $box->listIndex(), -1, 'editing clears the list selection' );
};

subtest 'page size follows the clipped popup' => sub {
  my $dialog = Local::ComboDialog->new(
    bounds => new_TRect( 0, 0, 40, 10 ), title => 'Test',
  );
  my $box = combo( 0 );
  $box->addItem( "Item $_" ) for 0 .. 11;
  $box->listIndex( 1 );
  $dialog->insert( $box );
  $dialog->setState( sfSelected, 1 );
  $dialog->setState( sfFocused, 1 );
  $box->select();

  is( $box->topIndex( 11 ), 7, 'top index uses five visible rows' );
  is( $box->listIndex(), 1, 'scrolling does not change the selection' );
  $box->topIndex( 0 );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbPgDn },
  ) );
  is( $box->listIndex(), 6, 'closed popup advances by five visible rows' );
  $box->listIndex( 1 );
  $dialog->pendingEvents( [
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbPgDn } ),
    TEvent->new( what => evKeyDown, keyDown => { keyCode => kbEsc } ),
  ] );
  $dialog->handleEvent( TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbF4 },
  ) );
  is( $box->listIndex(), 6, 'open popup advances by the same five rows' );
};

done_testing();
