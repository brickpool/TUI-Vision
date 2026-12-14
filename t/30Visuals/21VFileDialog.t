use strict;
use warnings;

use Test::More;

use Cwd qw( getcwd );
use File::Spec;
use File::Temp qw( tempdir );

BEGIN {
  use_ok 'TUI::Drivers::Const', qw( evBroadcast evNothing );
  use_ok 'TUI::Drivers::Event';
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Views::Const', qw( cmOK cmCancel );
  use_ok 'TUI::Views::Group';
  use_ok 'TUI::Visuals::Const', qw( cmNewSpec );
  use_ok 'TUI::Visuals::FileInputLine';
  use_ok 'TUI::Visuals::FileDialog';
}

my $original = getcwd();
my $dir = tempdir( CLEANUP => 1 );
my $file = File::Spec->catfile( $dir, 'example.dat' );
open my $fh, '>', $file or die "open $file: $!";
close $fh or die "close $file: $!";

my $dialog = new_VFileDialog( File::Spec->catfile( $dir, '*.txt' ), 'Files' );

subtest 'Construction' => sub {
  isa_ok( $dialog->input, VFileInputLine );
  is_deeply( $dialog->getBounds(), new_TRect( 12, 4, 68, 19 ),
    'dialog has the input variant bounds' );
  is_deeply( $dialog->frame->getBounds(), $dialog->getExtent(),
    'frame matches the resized dialog' );
  my $input = $dialog->input->getBounds();
  my $label = $dialog->input->label->getBounds();
  my $field = $dialog->input->inputLine->getBounds();
  ok( $label->{b}{x} <= $field->{a}{x}
      && $label->{a}{y} == $field->{a}{y},
    'label is to the left of the input field' );
  is( $input->{b}{y} - $input->{a}{y}, $field->{b}{y},
    'input group has no unused row below the field' );
  my $files = $dialog->fileBox->getBounds();
  my $dirs = $dialog->dirBox->getBounds();
  ok( $files->{a}{x} == $input->{a}{x}
      && $files->{b}{x} <= $dirs->{a}{x}
      && $dirs->{b}{x} == $input->{a}{x} + $field->{b}{x}
      && $files->{a}{y} > $input->{a}{y},
    'file and directory lists align with the input row' );
  my $ok = $dialog->firstThat(
    sub { $_[0]->isa( 'TUI::Dialogs::Button' ) && $_[0]->command == cmOK }
  )->getBounds();
  my $cancel = $dialog->firstThat(
    sub { $_[0]->isa( 'TUI::Dialogs::Button' ) && $_[0]->command == cmCancel }
  )->getBounds();
  ok( $ok->{a}{x} >= $input->{b}{x}
      && $ok->{a}{y} + 1 == $input->{a}{y} + $field->{a}{y}
      && $cancel->{a}{x} == $ok->{a}{x}
      && $cancel->{a}{y} >= $ok->{b}{y},
    'OK is beside the input and Cancel is below OK' );
  is( $dialog->input->inputLine->data, '*.txt', 'input starts with the mask' );
  is( $dialog->current, $dialog->input, 'input is initially selected' );
  $dialog->selectNext( 0 );
  is( $dialog->current, $dialog->fileBox,
    'forward navigation goes from input to file list' );
};

subtest 'New file specification' => sub {
  $dialog->input->select();
  $dialog->input->setData( ['*.dat'] );
  ok( !$dialog->valid( cmOK ), 'OK applies a mask without closing' );
  is( $dialog->fSpec, '*.dat', 'file specification is updated' );
  is( $dialog->fileBox->viewer->actualField, 'example.dat',
    'file list is refreshed' );
};

$dialog->fileBox->select();
$dialog->firstThat(
  sub { $_[0]->isa( 'TUI::Dialogs::Button' ) && $_[0]->command == cmOK }
)->select();
ok( $dialog->valid( cmOK ), 'OK accepts the focused file' );
is( $dialog->selected(), $file,
  'OK returns the focused file after moving focus to the button' );

undef $dialog;
is( getcwd(), $original, 'destroying the dialog restores the directory' );

$dialog = new_VFileDialog( File::Spec->catfile( $dir, '*.txt' ), 'Files' );
$dialog->input->setData( ['new.txt'] );
ok( $dialog->valid( cmOK ), 'OK accepts an entered filename' );
is( $dialog->selected(), File::Spec->catfile( $dir, 'new.txt' ),
  'OK returns the entered filename even when the list is empty' );
ok( $dialog->valid( cmCancel ), 'cancel remains valid' );
undef $dialog;

{
  local $TUI::App::Program::deskTop = TGroup->new(
    bounds => new_TRect( 0, 0, 80, 25 ),
  );
  $dialog = new_VFileDialog( File::Spec->catfile( $dir, '*.none' ), 'Files' );
  $dialog->fileBox->select();
  ok( !$dialog->valid( cmOK ), 'OK does not accept an empty file list' );
  undef $dialog;
}

done_testing();
