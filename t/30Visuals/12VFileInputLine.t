use strict;
use warnings;

use Test::More;

BEGIN {
  use_ok 'TUI::Drivers::Const', qw(
    :evXXXX
    kbEnter
  );
  use_ok 'TUI::Drivers::Event';
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Visuals::Const', qw(
    cmNewSpec
    cmSelected
  );
  use_ok 'TUI::Visuals::FileInputLine';
}

BEGIN {
  package Local::FileInputLineOwner;
  BEGIN {
    Test::More::use_ok 'TUI::toolkit';
    Test::More::use_ok 'TUI::Views::Group';
  }
  extends TGroup;
  has events => ( is => 'rw', default => sub { [] } );
  sub putEvent {
    my ( $self, $event ) = @_;
    push @{ $self->{events} }, $event;
    return;
  }
}

my $owner = Local::FileInputLineOwner->new( bounds => TRect->new() );
my $input = new_VFileInputLine( TRect->new(), 100, 'Name' );
$owner->insert( $input );

for my $case ( [ '*.txt', cmNewSpec ], [ 'example.txt', cmSelected ] ) {
  $input->setData( [ $case->[0] ] );
  my $enter = TEvent->new(
    what => evKeyDown,
    keyDown => { keyCode => kbEnter },
  );
  $input->handleEvent( $enter );
  is( $enter->{what}, evNothing, "$case->[0]: Enter is consumed" );
  my $event = shift @{ $owner->events };
  is( $event->{what}, evBroadcast, "$case->[0]: queues a broadcast" );
  is( $event->{message}{command}, $case->[1], "$case->[0]: command" );
  is( ${ $event->{message}{infoPtr} }, $case->[0], "$case->[0]: value" );
}

done_testing();
