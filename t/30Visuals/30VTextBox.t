use strict;
use warnings;

use Test::More;

BEGIN {
  use_ok 'TUI::Dialogs::InputLine';
  use_ok 'TUI::Drivers::Const', qw(
    evKeyDown evNothing evCommand kbTab kbLeft
  );
  use_ok 'TUI::Drivers::Event';
  use_ok 'TUI::Editors::Const', qw( cmCharLeft );
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Views::Const', qw( cmValid cmClose ofFirstClick ofFramed );
  use_ok 'TUI::Views::Group';
  use_ok 'TUI::Visuals::TextBox';
}

my $editor = new_VTextBox(
  new_TRect( 1, 1, 30, 5 ), undef, undef, undef, undef
);

subtest 'Dialog editor' => sub {
  ok( $editor->options & ofFramed, 'editor is framed' );
  ok( $editor->options & ofFirstClick, 'editor accepts the first click' );
  is( $editor->dataSize(), 0, 'editor contributes no dialog data' );
  $editor->isValid( 0 );
  $editor->modified( 1 );
  ok( $editor->valid( cmValid ), 'validity check always succeeds' );
  ok( $editor->valid( cmClose ), 'closing a modified editor succeeds' );
};

subtest 'Keyboard handling' => sub {
  my $group = TGroup->new( bounds => new_TRect( 0, 0, 40, 10 ) );
  my $input = TInputLine->new(
    bounds => new_TRect( 1, 6, 20, 7 ), maxLen => 20
  );
  $group->insert( $editor );
  $group->insert( $input );
  $editor->select();

  my $tab = TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbTab }
  );
  $group->handleEvent( $tab );
  is( $group->current, $input, 'Tab selects the next view' );
  is( $tab->{what}, evNothing, 'Tab is consumed' );

  my $left = TEvent->new(
    what => evKeyDown, keyDown => { keyCode => kbLeft }
  );
  $editor->convertEvent( $left );
  is( $left->{what}, evCommand, 'other keys use editor conversion' );
  is( $left->{message}{command}, cmCharLeft, 'left arrow moves the cursor' );
};

done_testing();
