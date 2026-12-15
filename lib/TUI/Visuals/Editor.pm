package TUI::Visuals::Editor;
# ABSTRACT: File editor for use in dialogs

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use Exporter 'import';
our @EXPORT = qw(
  VEditor
  new_VEditor
);

use TUI::toolkit;
use TUI::toolkit::Types qw( :is :types );

use TUI::Drivers::Const qw( evKeyDown );
use TUI::Editors::FileEditor;
use TUI::Views::Const qw( ofFirstClick ofFramed );

sub VEditor() { __PACKAGE__ }
sub name() { 'VEditor' }
sub new_VEditor { __PACKAGE__->from( @_ ) }

extends TFileEditor;

sub BUILD {    # void (\%args)
  my ( $self, $args ) = @_;
  assert ( @_ == 2 );
  assert ( is_Object $self );
  assert ( is_HashRef $args );
  $self->{options} |= ofFramed | ofFirstClick;
  return;
}

sub dataSize {    # $size ()
  state $sig = signature(
    method => Object,
    pos    => [],
  );
  $sig->( @_ );
  return 0;
}

sub convertEvent {    # void ($event)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $event ) = $sig->( @_ );
  if ( $event->{what} == evKeyDown
    && $event->{keyDown}{charScan}{charCode} == ord "\t"
  ) {
    $self->{owner}->selectNext( false );
    $self->clearEvent( $event );
  }
  else {
    $self->SUPER::convertEvent( $event );
  }
  return;
}

sub valid {    # $bool ($command)
  state $sig = signature(
    method => Object,
    pos    => [PositiveOrZeroInt],
  );
  $sig->( @_ );
  return true;
}

1;
