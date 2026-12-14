use strict;
use warnings;

use Test::More;
use Storable qw( freeze thaw );

BEGIN {
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Objects::StringCollection';
  use_ok 'TUI::Views::Const', qw( cmOK );
  use_ok 'TUI::Visuals::Button';
  use_ok 'TUI::Visuals::InputLine';
  use_ok 'TUI::Visuals::ListBox';
  use_ok 'TUI::Visuals::ScrollList';
}

subtest 'VButton Storable roundtrip' => sub {
  my $button = new_VButton( TRect->new(), 'Button', 300, 0 );
  my $restored = thaw( freeze( $button ) );
  isa_ok( $restored, VButton );
  is( $restored->{title}, 'Button', 'preserves button title' );
};

subtest 'VInputLine Storable roundtrip' => sub {
  my $input = new_VInputLine( TRect->new(), 20, 'Name' );
  my $restored = thaw( freeze( $input ) );
  isa_ok( $restored, VInputLine );
  is( $restored->inputLine->{maxLen}, 20, 'preserves input length' );
  is( $restored->label->link, $restored->inputLine, 'restores label link' );
};

subtest 'VListBox Storable roundtrip' => sub {
  my $listBox = new_VListBox( TRect->new(), 1, undef );
  my $items = TStringCollection->new( limit => 2, delta => 0 );
  $items->atInsert( 0, 'alpha' );
  $items->atInsert( 1, 'beta' );
  $listBox->newList( $items );
  $listBox->setFocusAction( 4321 );
  $listBox->focusItem( 1 );

  my $restored = thaw( freeze( $listBox ) );
  isa_ok( $restored, VListBox );
  is( $restored->focusAction, 4321, 'preserves focus action' );
  is( $restored->actualItem, 1, 'preserves focused index' );
  is( $restored->actualField, 'beta', 'preserves focused item' );
};

subtest 'VScrollList Storable roundtrip' => sub {
  my $items = TStringCollection->new( limit => 2, delta => 0 );
  $items->atInsert( 0, 'alpha' );
  $items->atInsert( 1, 'beta' );
  my $scrollList = new_VScrollList(
    TRect->new(), 'Files', $items, 10, 4321, 5678
  );

  my $restored = thaw( freeze( $scrollList ) );
  isa_ok( $restored, VScrollList );
  isa_ok( $restored->viewer, VListBox );
  is( $restored->selectAction, cmOK, 'preserves selection action' );
  is( $restored->viewer->focusAction, 4321, 'preserves focus action' );
  is( $restored->newListCommand, 5678, 'preserves new-list command' );
  is( $restored->list->at( 0 ), 'alpha', 'preserves initial list' );
  is( $restored->viewer->list->at( 1 ), 'beta',
    'preserves displayed list' );
  is( $restored->label->link, $restored->viewer, 'restores label link' );
};

done_testing();
