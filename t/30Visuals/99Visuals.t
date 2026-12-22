use strict;
use warnings;

use Test::More;

use File::Spec;
use File::Temp qw( tempdir );

BEGIN {
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::StdDlg::Const', qw( cmFileFocused );
  use_ok 'TUI::Visuals';
}

is( cmFileFocused, 102, 'Visuals does not replace the StdDlg constant' );
isa_ok( new_VButton( TRect->new(), 'Button', 300, 0 ), VButton );
isa_ok( new_VInfoDialog( TRect->new(), 'Status' ), VInfoDialog );
isa_ok( new_VTextBox( TRect->new(), undef, undef, undef, undef ), VTextBox );
my $dir = tempdir( CLEANUP => 1 );
isa_ok( new_VInputLine( TRect->new(), 20, 'Name' ), VInputLine );
isa_ok( new_VComboBox( new_TRect( 0, 0, 12, 1 ), 0 ), VComboBox );
isa_ok( new_VFileInputLine( TRect->new(), 20, 'Name' ), VFileInputLine );
isa_ok( new_VListBox( TRect->new(), 1, undef ), VListBox );
isa_ok( new_VScrollList( TRect->new(), '', undef, 0, 0, 0 ), VScrollList );
isa_ok( new_VFileDialog( File::Spec->catfile( $dir, '*' ), 'Files' ),
  VFileDialog );
isa_ok( new_VFileSelect( File::Spec->catfile( $dir, '*' ), 'Files' ),
  VFileSelect );

ok( defined &MsgBox, 'MsgBox() imported' );
ok( defined &InputBox, 'InputBox() imported' );
ok( defined &TextBox, 'TextBox() imported' );
ok( defined &FileOpen, 'FileOpen() imported' );
ok( defined &ListBox, 'ListBox() imported' );
ok( defined &ColorPalette, 'ColorPalette() imported' );
ok( defined &InfoBox, 'InfoBox() imported' );
ok( defined &CloseInfoBox, 'CloseInfoBox() imported' );

done_testing();
