use strict;
use warnings;

use Test::More;

BEGIN {
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Objects::StringCollection';
  use_ok 'TUI::Drivers::Const', qw(
    :evXXXX
    kbCtrlM
    kbEnter
    meDoubleClick
  );
  use_ok 'TUI::Drivers::Event';
  use_ok 'TUI::Views::Const', qw(
    cmOK
    sfActive
  );
  use_ok 'TUI::Visuals::ListBox';
  use_ok 'TUI::Visuals::ScrollList';
}

BEGIN {
  package Local::EventQueue;
  use TUI::toolkit;
  use TUI::Views::Group;
  extends TGroup;

  has events => ( is => 'rw', default => sub { [] } );
  has messages => ( is => 'rw', default => sub { [] } );

  sub getEvent {
    my ( $self, $event ) = @_;
    $event->{what} = main::evMouseUp();
    return;
  }

  sub putEvent {
    my ( $self, $event ) = @_;
    push @{ $self->{events} }, $event;
    return;
  }

  sub handleEvent {
    my ( $self, $event ) = @_;
    push @{ $self->{messages} }, {
      what    => $event->{what},
      command => $event->{message}{command},
      infoPtr => $event->{message}{infoPtr},
    };
    $event->{what} = main::evNothing();
    return;
  }
}

sub make_items {
  my $items = TStringCollection->new( limit => 2, delta => 0 );
  $items->atInsert( 0, 'alpha' );
  $items->atInsert( 1, 'beta' );
  return $items;
}

subtest 'layout and data transfer' => sub {
  my $scrollList = new_VScrollList(
    new_TRect( 3, 5, 23, 12 ), 'Files', make_items(), cmOK, 0, 900
  );

  isa_ok( $scrollList, VScrollList );
  isa_ok( $scrollList->viewer, VListBox );
  is_deeply( $scrollList->viewer->getBounds(), new_TRect( 0, 1, 19, 7 ),
    'list occupies the area below the label' );
  is_deeply( $scrollList->scrollBar->getBounds(), new_TRect( 19, 1, 20, 7 ),
    'scroll bar occupies the right edge' );
  is_deeply( $scrollList->label->getBounds(), new_TRect( 0, 0, 20, 1 ),
    'label occupies the top row' );
  is( $scrollList->label->link, $scrollList->viewer,
    'label links to the list' );
  is( $scrollList->dataSize(), 1, 'transfers one focused-item index' );

  $scrollList->setData( [1] );
  my @data;
  $scrollList->getData( \@data );
  is_deeply( \@data, [1], 'getData returns the focused-item index' );
  is( $scrollList->viewer->actualField, 'beta',
    'setData updates the focused item' );
};

subtest 'selection events' => sub {
  my $queue = Local::EventQueue->new(
    bounds => TRect->new( ax => 0, ay => 0, bx => 30, by => 10 ),
  );
  my $scrollList = new_VScrollList(
    TRect->new( ax => 0, ay => 0, bx => 20, by => 6 ),
    'Files', make_items(), cmOK, 0, 900,
  );
  $queue->insert( $scrollList );
  $scrollList->viewer->focusItem( 1 );

  my $mouse = TEvent->new(
    what  => evMouseDown,
    mouse => { eventFlags => meDoubleClick, where => [1, 2] },
  );
  $scrollList->handleEvent( $mouse );
  is( $mouse->{what}, evNothing, 'double-click event is consumed' );
  is( $queue->{events}[0]{what}, evCommand, 'cmOK is queued as a command' );
  is( $queue->{events}[0]{message}{command}, cmOK,
    'queues the select action' );
  is( ${ $queue->{events}[0]{message}{infoPtr} }, 'beta',
    'queues the selected item text' );

  my $broadcastQueue = Local::EventQueue->new(
    bounds => TRect->new( ax => 0, ay => 0, bx => 30, by => 10 ),
  );
  my $broadcastList = new_VScrollList(
    TRect->new( ax => 0, ay => 0, bx => 20, by => 6 ),
    'Files', make_items(), 4321, 0, 900,
  );
  $broadcastQueue->insert( $broadcastList );
  my $enter = TEvent->new(
    what    => evKeyDown,
    keyDown => { keyCode => kbEnter },
  );
  $broadcastList->handleEvent( $enter );
  is( $broadcastQueue->{messages}[0]{what}, evBroadcast,
    'non-cmOK selection sends a broadcast' );
  is( $broadcastQueue->{messages}[0]{command}, 4321,
    'Enter sends the configured action' );
  is( ${ $broadcastQueue->{messages}[0]{infoPtr} }, 'alpha',
    'broadcast includes the focused item' );

  my $ctrlM = TEvent->new(
    what    => evKeyDown,
    keyDown => { keyCode => kbCtrlM },
  );
  $broadcastList->handleEvent( $ctrlM );
  is( scalar @{ $broadcastQueue->{messages} }, 1,
    'Ctrl-M does not trigger the selection action' );

  $broadcastQueue->setState( sfActive, 1 );
  my $scroll = TEvent->new(
    what  => evMouseDown,
    mouse => { eventFlags => meDoubleClick, where => [19, 5] },
  );
  $broadcastList->handleEvent( $scroll );
  is( $broadcastList->scrollBar->value, 1, 'double-click scrolls the list' );
  is( scalar @{ $broadcastQueue->{messages} }, 1,
    'double-click on the scrollbar does not select an item' );
};

subtest 'new-list broadcast' => sub {
  my $scrollList = new_VScrollList(
    TRect->new( ax => 0, ay => 0, bx => 20, by => 6 ),
    'Files', make_items(), cmOK, 0, 900,
  );
  my $newItems = TStringCollection->new( limit => 1, delta => 0 );
  $newItems->atInsert( 0, 'gamma' );
  my $event = TEvent->new(
    what    => evBroadcast,
    message => { command => 900, infoPtr => $newItems },
  );

  $scrollList->handleEvent( $event );
  is( $event->{what}, evNothing, 'new-list broadcast is consumed' );
  is( $scrollList->viewer->list, $newItems, 'viewer adopts the new list' );
  is( $scrollList->viewer->actualField, 'gamma', 'new list is focused' );
};

done_testing();
