package TUI::Visuals::ScrollList;
# ABSTRACT: List box with a label and scroll bar

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use Exporter 'import';
our @EXPORT = qw(
  VScrollList
  new_VScrollList
);

use Storable;
use TUI::toolkit;
use TUI::toolkit::Types qw(
  Maybe
  is_HashRef
  is_Object
  is_Str
  :types
);

use TUI::Dialogs::Label;
use TUI::Drivers::Const qw(
  :evXXXX
  kbEnter
  meDoubleClick
);
use TUI::Objects::Rect;
use TUI::Views::Const qw(
  cmOK
  ofFirstClick
);
use TUI::Drivers::Event;
use TUI::Views::Group;
use TUI::Views::ScrollBar;
use TUI::Views::Util qw( message );
use TUI::Visuals::ListBox;

sub VScrollList() { __PACKAGE__ }
sub name() { 'VScrollList' }
sub new_VScrollList { __PACKAGE__->from( @_ ) }

extends TGroup;

has list           => ( is => 'rw' );
has selectAction   => ( is => 'rw', default => 0 );
has newListCommand => ( is => 'rw', default => 0 );
has viewer         => ( is => 'rw' );
has scrollBar      => ( is => 'rw' );
has label          => ( is => 'rw' );

sub BUILDARGS {    # \%args (%args)
  state $sig = signature(
    method => 1,
    named  => [
      bounds         => Object,
      mark           => Str,
      list           => Maybe[Object],
      selectAction   => PositiveOrZeroInt,
      focusAction    => PositiveOrZeroInt,
      newListCommand => PositiveOrZeroInt,
    ],
    caller_level => +1,
  );
  my ( $class, $args ) = $sig->( @_ );
  return { %$args };
}

sub BUILD {    # void (\%args)
  my ( $self, $args ) = @_;
  assert ( @_ == 2 );
  assert ( is_Object $self );
  assert ( is_HashRef $args );

  $self->{options}   |= ofFirstClick;
  $self->{eventMask} |= evBroadcast;

  my $extent = $self->getExtent();
  my ( $width, $height ) = ( $extent->{b}{x}, $extent->{b}{y} );

  $self->{scrollBar} = TScrollBar->new(
    bounds => TRect->new(
      ax => $width - 1,
      ay => 1,
      bx => $width,
      by => $height,
    ),
  );
  $self->insert( $self->{scrollBar} );

  $self->{viewer} = VListBox->new(
    bounds => TRect->new(
      ax => 0,
      ay => 1,
      bx => $width - 1,
      by => $height,
    ),
    numCols    => 1,
    vScrollBar => $self->{scrollBar},
  );
  $self->insert( $self->{viewer} );
  if ( $self->{list} ) {
    $self->{viewer}->newList( $self->{list} );
  }
  $self->{viewer}->setFocusAction( $args->{focusAction} );

  $self->{label} = TLabel->new(
    bounds => TRect->new( ax => 0, ay => 0, bx => $width, by => 1 ),
    text   => $args->{mark},
    link   => $self->{viewer},
  );
  $self->insert( $self->{label} );
  return;
}

sub from {    # $obj ($bounds, $mark, $list, $selectAction, $focusAction)
  state $sig = signature(
    method => 1,
    pos => [
      Object,
      Str,
      Maybe[Object],
      PositiveOrZeroInt,
      PositiveOrZeroInt,
      PositiveOrZeroInt,
    ],
  );
  my ( $class, @args ) = $sig->( @_ );
  return $class->new(
    bounds         => $args[0],
    mark           => $args[1],
    list           => $args[2],
    selectAction   => $args[3],
    focusAction    => $args[4],
    newListCommand => $args[5],
  );
}

sub dataSize {    # $size ()
  state $sig = signature(
    method => Object,
    pos    => [],
  );
  $sig->( @_ );
  return 1;
}

sub getData {    # void (\@rec)
  state $sig = signature(
    method => Object,
    pos    => [ArrayLike],
  );
  my ( $self, $rec ) = $sig->( @_ );
  $rec->[0] = $self->{viewer}{actualItem};
  return;
}

sub setData {    # void (\@rec)
  state $sig = signature(
    method => Object,
    pos    => [ArrayLike],
  );
  my ( $self, $rec ) = $sig->( @_ );
  $self->{viewer}->focusItem( $rec->[0] );
  return;
}

sub handleEvent {    # void ($event)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $event ) = $sig->( @_ );

  my $select =
    ( $event->{what} == evMouseDown
      && ( $event->{mouse}{eventFlags} & meDoubleClick )
      && $self->{viewer}->mouseInView( $event->{mouse}{where} ) )
    || ( $event->{what} == evKeyDown
      && $event->{keyDown}{keyCode} == kbEnter );

  if ( $select ) {
    if ( $self->{selectAction} == cmOK ) {
      my $selection = TEvent->new(
        what    => evCommand,
        message => {
          command => $self->{selectAction},
          infoPtr => \$self->{viewer}{actualField},
        },
      );
      $self->putEvent( $selection );
    }
    else {
      message( $self->{owner}, evBroadcast, $self->{selectAction},
        \$self->{viewer}{actualField} );
    }
    $self->clearEvent( $event );
  }
  else {
    $self->SUPER::handleEvent( $event );
  }

  if ( $event->{what} == evBroadcast
       && $self->{newListCommand}
       && $event->{message}{command} == $self->{newListCommand}
    ) {
    $self->{viewer}->newList( $event->{message}{infoPtr} );
    $self->clearEvent( $event );
  }
  return;
}

sub write :method {    # void ($os)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $os ) = $sig->( @_ );
  $self->SUPER::write( $os );
  $os->put(
    $self->{list},
    $self->{selectAction},
    $self->{newListCommand},
    $self->{viewer},
    $self->{scrollBar},
    $self->{label},
  );
  return;
}

sub read :method {    # $self ($is)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $is ) = $sig->( @_ );
  $self->SUPER::read( $is );
  $self->{list} = $is->get();
  $self->{selectAction} = $is->get();
  $self->{newListCommand} = $is->get();
  $self->{viewer} = $is->get();
  $self->{scrollBar} = $is->get();
  $self->{label} = $is->get();
  return $self;
}

sub build {    # $obj ()
  my ( $class ) = @_;
  assert ( @_ == 1 );
  assert ( is_Str $class );
  assert ( Storable::is_retrieving );
  return $class->new(
    bounds         => TRect->new(),
    mark           => '',
    list           => undef,
    selectAction   => 0,
    focusAction    => 0,
    newListCommand => 0,
  );
}

1;
