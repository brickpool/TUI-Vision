use strict;
use warnings;

use Test::More;

BEGIN {
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Visuals::Combo::Item';
  use_ok 'TUI::Visuals::Combo::Box';
}

subtest 'selection and replacement' => sub {
  my $items = new_TComboItem(
    'Alpha', 1,
    new_TComboItem( 'Beta', 2, undef )
  );
  my $box = new_TComboBox( new_TRect( 0, 0, 20, 1 ), $items );
  is( $box->text(), 'Alpha', 'source box defaults to the first item' );

  $box->focusItem( 1 );
  is( $box->text(),  'Beta', 'focusing an item updates its text' );
  is( $box->value(), 2,      'focusing an item updates its value' );

  $box->newList( $items );
  is( $box->focused(), 0, 'replacement list defaults to the first item' );
};

done_testing();
