use strict;
use warnings;

use Test::More;

BEGIN {
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Visuals::Button';
  use_ok 'TUI::Visuals::InputLine';
  use_ok 'TUI::Visuals::ListBox';
  use_ok 'TUI::Visuals::ScrollList';
}

isa_ok(
  VButton->new(
    bounds  => TRect->new(),
    title   => 'Button',
    command => 300,
    flags   => 0,
  ),
  VButton
);
isa_ok( new_VButton( TRect->new(), 'Button', 300, 0 ), VButton );
isa_ok(
  VInputLine->new( bounds => TRect->new(), maxLen => 20, label => 'Name' ),
  VInputLine
);
isa_ok( new_VListBox( TRect->new(), 1, undef ), VListBox );
isa_ok(
  VScrollList->new(
    bounds         => TRect->new(),
    mark           => '',
    list           => undef,
    selectAction   => 0,
    focusAction    => 0,
    newListCommand => 0,
  ),
  VScrollList
);

done_testing();
