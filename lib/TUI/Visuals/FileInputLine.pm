package TUI::Visuals::FileInputLine;
# ABSTRACT: File selection input line with an associated label

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use Exporter 'import';
our @EXPORT = qw(
  VFileInputLine
  new_VFileInputLine
);

use Cwd qw( getcwd );
use File::Spec;
use TUI::toolkit;
use TUI::toolkit::Types qw(
  is_Object
  :types
);

use TUI::Common::Text;
use TUI::Drivers::Const qw(
  evBroadcast
  evKeyDown
  evMouseDown
  kbEnter
  meDoubleClick
);
use TUI::Drivers::Event;
use TUI::MsgBox;
use TUI::Views::Const qw(
  cmOK
  focusedEvents
  phPreProcess
);
use TUI::Views::Util qw( message );
use TUI::Visuals::Const qw(
  cmNewSpec
  cmSelected
);
use TUI::Visuals::InputLine;

sub VFileInputLine() { __PACKAGE__ }
sub name() { 'VFileInputLine' }
sub new_VFileInputLine { __PACKAGE__->from( @_ ) }

extends VInputLine;

my $selectionCommand = sub {    # $command|undef ($self)
  my ( $self ) = @_;
  assert ( @_ == 1 );
  assert ( is_Object $self );

  my $text = $self->{inputLine}->data();
  my $oldDir = getcwd();
  if ( !defined $oldDir ) {
    messageBox( $TUI::StdDlg::FileDialog::invalidDriveText,
      mfError | mfOKButton );
  }
  elsif ( !length $text ) {
    messageBox( $TUI::StdDlg::FileDialog::invalidFileText,
      mfError | mfOKButton );
  }
  else {
    my $full = File::Spec->rel2abs( $text, $oldDir );
    my ( $volume, $dir, $file ) =
      File::Spec->splitpath( $full, $text =~ m{[\\/]$} );
    my $path = File::Spec->catpath( $volume, $dir, '' );
    if ( $file =~ /[;+,='"<>|\[\]\\]/ ) {
      messageBox( $TUI::StdDlg::FileDialog::invalidFileText,
        mfError | mfOKButton );
    }
    elsif ( !chdir $path ) {
      messageBox( $TUI::StdDlg::FileDialog::invalidDriveText,
        mfError | mfOKButton );
    }
    elsif ( !chdir $oldDir ) {
      messageBox( $TUI::StdDlg::FileDialog::invalidDriveText,
        mfError | mfOKButton );
    }
    else {
      return $text =~ /[?*]/ || $text =~ m{[\\/]$}
        ? cmNewSpec : cmSelected;
    }
  }
  return undef;
};

sub handleEvent {    # void ($event)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $event ) = $sig->( @_ );

  if ( $self->{owner} && $self->{owner}{phase} == phPreProcess
    && $event->{what} & focusedEvents
  ) {
    $self->SUPER::handleEvent( $event );
    return;
  }

  my $activate =
    ( $event->{what} == evKeyDown
      && $event->{keyDown}{keyCode} == kbEnter )
    || ( $event->{what} == evMouseDown
      && ( $event->{mouse}{eventFlags} & meDoubleClick ) );
  unless ( $activate ) {
    $self->SUPER::handleEvent( $event );
    return;
  }

  my $command = $self->$selectionCommand();
  if ( defined $command ) {
    my $selection = TEvent->new(
      what => evBroadcast,
      message => {
        command => $command,
        infoPtr => \$self->{inputLine}{data},
      },
    );
    $self->putEvent( $selection );
  }
  $self->clearEvent( $event );
  return;
}

sub valid {    # $bool ($command)
  state $sig = signature(
    method => Object,
    pos    => [PositiveOrZeroInt],
  );
  my ( $self, $command ) = $sig->( @_ );
  return false unless $self->SUPER::valid( $command );
  return true unless $command == cmOK;

  my $selection = $self->$selectionCommand();
  return false unless defined $selection;
  if ( $selection == cmNewSpec ) {
    message( $self->{owner}, evBroadcast, cmNewSpec,
      \$self->{inputLine}{data} );
    return false;
  }
  return true;
}

1;
