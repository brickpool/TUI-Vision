package TUI::Visuals::FileDialog;
# ABSTRACT: File selection dialog with an input line

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use Exporter 'import';
our @EXPORT = qw(
  VFileDialog
  new_VFileDialog
);

use Carp ();
use Cwd qw( getcwd );
use File::Spec;
use Storable;
use TUI::toolkit;
use TUI::toolkit::Types qw(
  Maybe
  is_Object
  is_Str
  :types
);

use TUI::Common::Text;
use TUI::Dialogs::Button;
use TUI::Dialogs::Dialog;
use TUI::Drivers::Const qw( evBroadcast );
use TUI::MsgBox;
use TUI::Objects::Rect;
use TUI::Views::Const qw(
  cmOK
  cmCancel
);
use TUI::Views::Util qw( message );
use TUI::Visuals::Const qw(
  cmNewList
  cmNewSpec
);
use TUI::Visuals::FileInputLine;
use TUI::Visuals::FileSelect;

sub VFileDialog() { __PACKAGE__ }
sub name() { 'VFileDialog' }
sub new_VFileDialog { __PACKAGE__->from( @_ ) }

extends VFileSelect;

has input => ( is => 'rw' );

sub BUILD {    # void (\%args)
  my ( $self, $args ) = @_;
  assert ( @_ == 2 );
  assert ( is_Object $self );

  # Set new default bounds for this dialog
  $self->changeBounds( TRect->new( ax => 13, ay => 4, bx => 66, by => 21 ) );

  # Move existing dialog elements to their new positions
  $self->{fileBox}->moveTo( 3, 5 );
  $self->{dirBox}->moveTo( 21, 5 );
  $self->firstThat(
    sub { $_[0]->isa( TButton ) && $_[0]->command == cmOK }
  )->moveTo( 39, 2 );
  $self->firstThat(
    sub { $_[0]->isa( TButton ) && $_[0]->command == cmCancel }
  )->moveTo( 39, 5 );

  # Insert the input line for the file name
  $self->{input} = VFileInputLine->new(
    bounds => TRect->new( ax => 2, ay => 3, bx => 36, by => 4 ),
    maxLen => 100,
    label  => 'File ~N~ame:',
  );
  $self->{input}->label->changeBounds(
    TRect->new( ax => 0, ay => 0, bx => 12, by => 1 )
  );
  $self->{input}->inputLine->changeBounds(
    TRect->new( ax => 11, ay => 0, bx => 34, by => 1 )
  );
  $self->{input}->changeBounds(
    TRect->new( ax => 2, ay => 3, bx => 36, by => 4 )
  );
  $self->insertBefore( $self->{input}, $self->{last} );

  $self->selectNext( false );
  $self->{input}->setData( [ $self->{fSpec} ] );
  return;
}

sub from {    # $obj ($path, $header)
  state $sig = signature(
    method => 1,
    pos    => [Str, Str],
  );
  my ( $class, $path, $header ) = $sig->( @_ );
  return $class->new( path => $path, header => $header );
}

sub setCurrent {    # void ($view|undef, $mode)
  state $sig = signature(
    method => Object,
    pos    => [Maybe[Object], PositiveOrZeroInt],
  );
  my ( $self, $view, $mode ) = $sig->( @_ );
  if ( $self->{input} && $self->{fileBox} && $self->{current}
    && $self->{current} == $self->{fileBox}
    && ( !$view || $view != $self->{fileBox} )
  ) {
    my $viewer = $self->{fileBox}->viewer();
    $self->{input}->setData(
      [ $viewer->list()->getCount() ? $viewer->{actualField} : '' ]
    );
  }
  $self->SUPER::setCurrent( $view, $mode );
  return;
}

sub handleEvent {    # void ($event)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $event ) = $sig->( @_ );
  $self->SUPER::handleEvent( $event );
  return unless $event->{what} == evBroadcast
    && $event->{message}{command} == cmNewSpec;

  my $text = $self->{input}->inputLine->data();
  my $full = File::Spec->rel2abs( $text, $self->{fPath} );
  my ( $volume, $dir, $spec ) =
    File::Spec->splitpath( $full, $text =~ m{[\\/]$} );
  $spec = $self->{fSpec} unless length $spec;
  return unless $spec =~ /[?*]/;

  my $target = File::Spec->catpath( $volume, $dir, '' );
  my $oldDir = getcwd();
  my $invalidDriveText = $TUI::StdDlg::FileDialog::invalidDriveText;
  if ( !defined $oldDir || !chdir $target ) {
    messageBox( $invalidDriveText, mfError | mfOKButton );
  }
  else {
    $self->{oldDir} //= $oldDir;
    my $newDir = getcwd();
    my ( $oldPath, $oldSpec ) = ( $self->{fPath}, $self->{fSpec} );
    if ( defined $newDir ) {
      $self->{fPath} = $newDir;
      $self->{fSpec} = $spec;
      if ( $self->readDisk() ) {
        message( $self->{dirBox}, evBroadcast, cmNewList, $self->{dirList} );
        message( $self->{fileBox}, evBroadcast, cmNewList, $self->{fileList} );
        $self->{input}->inputLine->setData( [ $spec ] );
        $self->clearEvent( $event );
        return;
      }
      ( $self->{fPath}, $self->{fSpec} ) = ( $oldPath, $oldSpec );
    }
    else {
      messageBox( $invalidDriveText, mfError | mfOKButton );
    }
    chdir( $oldDir ) 
      or messageBox( $invalidDriveText, mfError | mfOKButton );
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
  my $pending = false;
  my $selected = $self->{selFile};
  if ( $command == cmOK ) {
    if ( length $self->{selFile} ) {
      $self->{input}->setData( [ $self->{selFile} ] );
    }
    elsif ( $self->{current} && $self->{current} == $self->{fileBox} ) {
      my $viewer = $self->{fileBox}->viewer();
      $self->{input}->setData(
        [ $viewer->list()->getCount() ? $viewer->{actualField} : '' ]
      );
    }
    if ( !length $self->{selFile} ) {
      my $text = $self->{input}->inputLine->data();
      if ( length $text && $text !~ /[?*]/ && $text !~ m{[\\/]$} ) {
        $self->{selFile} = $text;
        $pending = true;
      }
    }
  }
  unless ( $self->SUPER::valid( $command ) ) {
    $self->{selFile} = '' if $pending;
    return false;
  }
  if ( $command == cmOK ) {
    $self->{selFile} = length $selected
      ? $selected : $self->{input}->inputLine->data();
  }
  return true;
}

sub write :method {    # void ($os)
  state $sig = signature(
    method => Object, 
    pos    => [Object]
  );
  my ( $self, $os ) = $sig->( @_ );
  $self->SUPER::write( $os );
  $os->put( $self->{input} );
  return;
}

sub read :method {    # $self ($is)
  state $sig = signature(
    method => Object, 
    pos    => [Object]
  );
  my ( $self, $is ) = $sig->( @_ );
  $self->SUPER::read( $is );
  $self->{input} = $is->get();
  return $self;
}

sub build {    # $obj ()
  my ( $class ) = @_;
  assert ( @_ == 1 );
  assert ( is_Str $class );
  assert ( Storable::is_retrieving );
  return $class->new( path => '', header => '' );
}

1;
