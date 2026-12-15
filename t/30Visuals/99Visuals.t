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
isa_ok( new_VEditor( TRect->new(), undef, undef, undef, undef ), VEditor );
my $dir = tempdir( CLEANUP => 1 );
isa_ok( new_VInputLine( TRect->new(), 20, 'Name' ), VInputLine );
isa_ok( new_VFileInputLine( TRect->new(), 20, 'Name' ), VFileInputLine );
isa_ok( new_VListBox( TRect->new(), 1, undef ), VListBox );
isa_ok( new_VScrollList( TRect->new(), '', undef, 0, 0, 0 ), VScrollList );
isa_ok( new_VFileInput( File::Spec->catfile( $dir, '*' ), 'Files' ),
  VFileInput );
isa_ok( new_VFileSelect( File::Spec->catfile( $dir, '*' ), 'Files' ),
  VFileSelect );

done_testing();
