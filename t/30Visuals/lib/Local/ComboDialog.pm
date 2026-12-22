package Local::ComboDialog;

use strict;
use warnings;

use Scalar::Util qw( refaddr );
use Test::More ();

BEGIN {
  Test::More::use_ok 'TUI::toolkit';
  Test::More::use_ok 'TUI::Dialogs::Dialog';
  Test::More::use_ok 'TUI::Drivers::Const', qw( evBroadcast );
  Test::More::use_ok 'TUI::Drivers::Event';
  Test::More::use_ok 'TUI::Visuals::Const', qw(
    cmComboBoxSelectionChanged cmComboBoxTextChanged
  );
}

extends TDialog;

has pendingEvents     => ( is => 'rw', default => [] );
has selectionMessages => ( is => 'rw', default => 0 );
has textMessages      => ( is => 'rw', default => 0 );
has comboMessages     => ( is => 'rw', default => [] );

sub getEvent {
  my ( $self, $event ) = @_;
  my $next = shift @{ $self->{pendingEvents} };
  die 'No queued combo dialog event' unless $next;
  $event->assign( $next );
  return;
}

sub putEvent {
  my ( $self, $event ) = @_;
  my $copy = TEvent->new();
  $copy->assign( $event );
  unshift @{ $self->{pendingEvents} }, $copy;
  return;
}

sub handleEvent {
  my ( $self, $event ) = @_;
  if ( $event->{what} == evBroadcast ) {
    my $command = $event->{message}{command};
    if ( $command == cmComboBoxSelectionChanged
      || $command == cmComboBoxTextChanged
    ) {
      $self->{selectionMessages}++
        if $command == cmComboBoxSelectionChanged;
      $self->{textMessages}++
        if $command == cmComboBoxTextChanged;
      push @{ $self->{comboMessages} },
        [ $command, refaddr( $event->{message}{infoPtr} ) ];
    }
  }
  return $self->SUPER::handleEvent( $event );
}

1;
