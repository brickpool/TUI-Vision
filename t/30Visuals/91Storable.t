use strict;
use warnings;

use Test::More;

use File::Spec;
use File::Temp qw( tempdir );
use Storable qw( freeze thaw );

BEGIN {
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Objects::Stream';
  use_ok 'TUI::Objects::StringCollection';
  use_ok 'TUI::Views::Const', qw( cmOK );
  use_ok 'TUI::Visuals::Button';
  use_ok 'TUI::Visuals::TextBox';
  use_ok 'TUI::Visuals::InputLine';
  use_ok 'TUI::Visuals::FileInputLine';
  use_ok 'TUI::Visuals::ListBox';
  use_ok 'TUI::Visuals::ScrollList';
  use_ok 'TUI::Visuals::FileSelect';
  use_ok 'TUI::Visuals::FileDialog';
}

subtest 'VButton Storable roundtrip' => sub {
  my $button = new_VButton( TRect->new(), 'Button', 300, 0 );
  for my $color ( 2, 5 ) {
    $button->backColor( $color );
    my $restored = thaw( freeze( $button ) );
    isa_ok( $restored, VButton );
    is( $restored->{title}, 'Button', 'preserves button title' );
    is( $restored->backColor(), $color, 'preserves background color' );
  }
};

subtest 'VTextBox Storable roundtrip' => sub {
  my $dir = tempdir( CLEANUP => 1 );
  my $file = File::Spec->catfile( $dir, 'example.txt' );
  open my $fh, '>', $file or die "open $file: $!";
  print {$fh} 'Example' or die "write $file: $!";
  close $fh or die "close $file: $!";
  my $editor = new_VTextBox( TRect->new(), undef, undef, undef, $file );
  my $restored = thaw( freeze( $editor ) );
  isa_ok( $restored, VTextBox );
  is( $restored->fileName, $file, 'preserves the file name' );
  is( $restored->buffer, 'Example', 'restored editor loads the file' );
};

subtest 'VInputLine Storable roundtrip' => sub {
  my $input = new_VInputLine( TRect->new(), 20, 'Name' );
  my $restored = thaw( freeze( $input ) );
  isa_ok( $restored, VInputLine );
  is( $restored->inputLine->{maxLen}, 20, 'preserves input length' );
  is( $restored->label->link, $restored->inputLine, 'restores label link' );
};

subtest 'VFileInputLine Storable roundtrip' => sub {
  my $input = new_VFileInputLine( TRect->new(), 20, 'Name' );
  $input->setData( ['example.txt'] );
  my $restored = thaw( freeze( $input ) );
  isa_ok( $restored, VFileInputLine );
  is( $restored->inputLine->data, 'example.txt', 'preserves input text' );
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

subtest 'VFileSelect Storable roundtrip' => sub {
  my $dir = tempdir( CLEANUP => 1 );
  my $dialog = new_VFileSelect(
    File::Spec->catfile( $dir, '*.txt' ), 'Files'
  );
  my $restored = thaw( freeze( $dialog ) );
  isa_ok( $restored, VFileSelect );
  is( $restored->fSpec, '*.txt', 'preserves file specification' );
  isa_ok( $restored->fileBox, VScrollList );
  isa_ok( $restored->dirBox, VScrollList );
};

subtest 'VFileDialog Storable roundtrip' => sub {
  my $dir = tempdir( CLEANUP => 1 );
  my $dialog = new_VFileDialog(
    File::Spec->catfile( $dir, '*.txt' ), 'Files'
  );
  $dialog->input->inputLine->setData( ['other.txt'] );
  my $restored = thaw( freeze( $dialog ) );
  isa_ok( $restored, VFileDialog );
  isa_ok( $restored->input, VFileInputLine );
  is( $restored->input->owner, $restored, 'restores input ownership' );
  is( $restored->input->inputLine->data, 'other.txt',
    'preserves input text' );
};

done_testing();
