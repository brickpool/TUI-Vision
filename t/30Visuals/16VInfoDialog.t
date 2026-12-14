use strict;
use warnings;

use Test::More;

BEGIN {
  use_ok 'TUI::Drivers::Const', qw(
    evCommand
    evKeyDown
    evNothing
    kbEsc
  );
  use_ok 'TUI::Drivers::Event';
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Views::Const', qw( cmClose );
  use_ok 'TUI::Views::Group';
  use_ok 'TUI::Visuals::InfoDialog';
}

my $desktop = TGroup->new(
  bounds => TRect->new( ax => 0, ay => 0, bx => 80, by => 25 ),
);
my $dialog = new_VInfoDialog(
  TRect->new( ax => 10, ay => 5, bx => 40, by => 10 ), 'Status'
);
$desktop->insert( $dialog );

my $escape = TEvent->new(
  what    => evKeyDown,
  keyDown => { keyCode => kbEsc },
);
$dialog->handleEvent( $escape );
is( $escape->{what}, evNothing, 'other events reach the base dialog' );

my $close = TEvent->new(
  what    => evCommand,
  message => { command => cmClose },
);
$dialog->handleEvent( $close );
is( $close->{what}, evNothing, 'close command is consumed' );
ok( !$desktop->first(), 'close command removes the dialog' );

done_testing();
