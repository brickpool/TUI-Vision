package TUI::Visuals::InfoDialog;
# ABSTRACT: Nonmodal dialog with closeable buttons

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use Exporter 'import';
our @EXPORT = qw(
  VInfoDialog
  new_VInfoDialog
);

use TUI::toolkit;
use TUI::toolkit::Types qw( :Object );

use TUI::Dialogs::Dialog;
use TUI::Drivers::Const qw( evCommand );
use TUI::Views::Const qw( cmCancel cmNo cmOK cmYes );

sub VInfoDialog() { __PACKAGE__ }
sub name() { 'VInfoDialog' }
sub new_VInfoDialog { __PACKAGE__->from( @_ ) }

extends TDialog;

sub handleEvent {    # void ($event)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $event ) = $sig->( @_ );

  my $source = $event->{message}{infoPtr}
    if $event->{what} == evCommand;
  if ( is_Object $source
    && $source->isa( 'TUI::Dialogs::Button' )
    && $source->{owner} && $source->{owner} == $self
    && $source->command == $event->{message}{command}
    && ( $source->command == cmOK || $source->command == cmYes
      || $source->command == cmCancel || $source->command == cmNo )
  ) {
    $self->clearEvent( $event );
    $self->close();
  }
  else {
    $self->SUPER::handleEvent( $event );
  }
  return;
}

1;
