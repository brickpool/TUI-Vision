use strict;
use warnings;

use Test::More;

use Cwd qw( getcwd );
use File::Spec;
use File::Temp qw( tempdir );

BEGIN {
  use_ok 'TUI::Drivers::Const', qw( :evXXXX );
  use_ok 'TUI::Drivers::Event';
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Views::Const', qw( cmOK cmCancel );
  use_ok 'TUI::Views::Group';
  use_ok 'TUI::Visuals::Const', qw( cmDirSelected );
  use_ok 'TUI::Visuals::FileSelect';
}

my $original = getcwd();
my $dir = tempdir( CLEANUP => 1 );
my $child = File::Spec->catdir( $dir, 'child' );
mkdir $child or die "mkdir $child: $!";
for my $file (
  File::Spec->catfile( $dir, 'alpha.txt' ),
  File::Spec->catfile( $dir, 'other.dat' ),
  File::Spec->catfile( $child, 'nested.txt' ),
) {
  open my $fh, '>', $file or die "open $file: $!";
  close $fh or die "close $file: $!";
}

my $dialog = new_VFileSelect( File::Spec->catfile( $dir, '*.txt' ), 'Files' );

subtest 'Construction' => sub {
  is_deeply( $dialog->getBounds(), new_TRect( 12, 5, 68, 17 ),
    'dialog has the file selection bounds' );
  is( File::Spec->canonpath( getcwd() ), File::Spec->canonpath( $dir ),
    'constructor changes to the requested directory' );
  is( $dialog->fileBox->viewer->list->getCount(), 1, 'wildcard filters files' );
  is( $dialog->fileBox->viewer->actualField, 'alpha.txt', 'first file focused' );
};

subtest 'Directory selection' => sub {
  my $name = 'child';
  my $event = TEvent->new(
    what => evBroadcast,
    message => { command => cmDirSelected, infoPtr => \$name },
  );
  $dialog->handleEvent( $event );
  is( $event->{what}, evNothing, 'directory selection is consumed' );
  is( File::Spec->canonpath( getcwd() ), File::Spec->canonpath( $child ),
    'directory selection changes directory' );
  is( $dialog->fileBox->viewer->actualField, 'nested.txt',
    'file list is refreshed' );
};

ok( $dialog->valid( cmOK ), 'OK accepts the focused file' );
is( $dialog->selected(), File::Spec->catfile( $child, 'nested.txt' ),
  'OK returns the focused file in the current directory' );
ok( $dialog->valid( cmCancel ), 'cancel remains valid' );

undef $dialog;
is( getcwd(), $original, 'destroying the dialog restores the directory' );

{
  local $TUI::App::Program::deskTop = TGroup->new(
    bounds => new_TRect( 0, 0, 80, 25 ),
  );
  $dialog = new_VFileSelect( File::Spec->catfile( $dir, '*.none' ), 'Files' );
  ok( !$dialog->valid( cmOK ), 'OK does not accept an empty file list' );
  undef $dialog;
}

done_testing();
