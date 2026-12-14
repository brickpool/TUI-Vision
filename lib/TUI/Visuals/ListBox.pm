package TUI::Visuals::ListBox;
# ABSTRACT: List box with a focus-item broadcast

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use Exporter 'import';
our @EXPORT = qw(
  VListBox
  new_VListBox
);

use Storable;
use TUI::toolkit;
use TUI::toolkit::Types qw(
  is_Object
  :types
);

use TUI::Dialogs::ListBox;
use TUI::Drivers::Const qw( evBroadcast );
use TUI::Views::Util qw( message );

sub VListBox() { __PACKAGE__ }
sub name() { 'VListBox' }
sub new_VListBox { __PACKAGE__->from( @_ ) }

extends TListBox;

has focusAction => ( is => 'rw', default => 0 );
has actualItem  => ( is => 'rw', default => 0 );
has actualField => ( is => 'rw', default => '' );

sub getData {    # void (\@rec)
  state $sig = signature(
    method => Object,
    pos    => [ArrayLike],
  );
  $sig->( @_ );
  return;
}

sub focusItem {    # void ($item)
  state $sig = signature(
    method => Object,
    pos    => [Int],
  );
  my ( $self, $item ) = $sig->( @_ );

  $self->SUPER::focusItem( $item );
  my $itemText = $self->list()->at( $item );
  $self->{actualItem}  = $item;
  $self->{actualField} = $itemText;
  if ( $self->{focusAction} ) {
    message( $self->{owner}, evBroadcast, $self->{focusAction},
      \$self->{actualField} );
  }
  return;
}

sub setFocusAction {    # void ($action)
  state $sig = signature(
    method => Object,
    pos    => [PositiveOrZeroInt],
  );
  my ( $self, $action ) = $sig->( @_ );
  $self->{focusAction} = $action;
  return;
}

sub write :method {    # void ($os)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $os ) = $sig->( @_ );
  $self->SUPER::write( $os );
  $os->put( $self->{focusAction}, $self->{actualItem},
    $self->{actualField} );
  return;
}

sub read :method {    # $self ($is)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $is ) = $sig->( @_ );
  $self->SUPER::read( $is );
  $self->{focusAction} = $is->get();
  $self->{actualItem} = $is->get();
  $self->{actualField} = $is->get();
  return $self;
}

1;
