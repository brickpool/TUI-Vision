use strict;
use warnings;

use Test::More;

use File::Spec;
use File::Temp qw( tempdir );

BEGIN {
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Visuals::Button';
  use_ok 'TUI::Visuals::Const';
  use_ok 'TUI::Visuals::TextBox';
  use_ok 'TUI::Visuals::InputLine';
  use_ok 'TUI::Visuals::FileInputLine';
  use_ok 'TUI::Visuals::ListBox';
  use_ok 'TUI::Visuals::ScrollList';
  use_ok 'TUI::Visuals::InfoDialog';
  use_ok 'TUI::Visuals::FileSelect';
  use_ok 'TUI::Visuals::FileDialog';
  use_ok 'TUI::Visuals::Utils';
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
isa_ok( VInfoDialog->new( bounds => TRect->new(), title => 'Status' ),
  VInfoDialog );
isa_ok(
  VTextBox->new(
    bounds => TRect->new(), hScrollBar => undef, vScrollBar => undef,
    indicator => undef, fileName => undef,
  ),
  VTextBox
);
isa_ok(
  VInputLine->new( bounds => TRect->new(), maxLen => 20, label => 'Name' ),
  VInputLine
);
isa_ok(
  VFileInputLine->new(
    bounds => TRect->new(), maxLen => 20, label => 'Name'
  ),
  VFileInputLine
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
my $dir = tempdir( CLEANUP => 1 );
isa_ok(
  VFileSelect->new(
    path   => File::Spec->catfile( $dir, '*' ),
    header => 'Files',
  ),
  VFileSelect
);
isa_ok(
  VFileDialog->new(
    path   => File::Spec->catfile( $dir, '*' ),
    header => 'Files',
  ),
  VFileDialog
);

done_testing();
