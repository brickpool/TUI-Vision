package TUI::Visuals::FileSelect;
# ABSTRACT: File selection dialog without an input line

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use Exporter 'import';
our @EXPORT = qw(
  VFileSelect
  new_VFileSelect
);

use Carp ();
use Cwd qw( getcwd );
use File::Spec;
use Storable;
use TUI::toolkit;
use TUI::toolkit::Types qw(
  :is
  :types
);

use TUI::Common::Text;
use TUI::Dialogs::Const qw(
  bfDefault
  bfNormal
);
use TUI::Dialogs::Dialog;
use TUI::Drivers::Const qw(
  evBroadcast
  evCommand
);
use TUI::Drivers::Event;
use TUI::MsgBox;
use TUI::Objects::Rect;
use TUI::Objects::StringCollection;
use TUI::StdDlg::Const qw( :FA_ );
use TUI::StdDlg::Dir qw(
  findfirst
  findnext
);
use TUI::StdDlg::Dos;
use TUI::StdDlg::Util qw( driveValid );
use TUI::Views::Const qw(
  cmCancel
  cmOK
  ofCentered
);
use TUI::Views::Util qw( message );
use TUI::Visuals::Button;
use TUI::Visuals::Const qw( :cmXXXX );
use TUI::Visuals::ScrollList;

sub VFileSelect() { __PACKAGE__ }
sub name() { 'VFileSelect' }
sub new_VFileSelect { __PACKAGE__->from( @_ ) }

extends TDialog;

has selFile  => ( is => 'rw', default => '' );
has dirList  => ( is => 'rw' );
has fileList => ( is => 'rw' );
has dirBox   => ( is => 'rw' );
has fileBox  => ( is => 'rw' );
has oldDir   => ( is => 'rw' );
has fPath    => ( is => 'rw', default => '' );
has fSpec    => ( is => 'rw', default => '' );

sub BUILDARGS {    # \%args (%args)
  state $sig = signature(
    method => 1,
    named  => [
      path => Str,
      header => Str 
    ],
    caller_level => +1,
  );
  my ( $class, $args1 ) = $sig->( @_ );
  local $Carp::CarpLevel = $Carp::CarpLevel + 1;
  my $args2 = $class->SUPER::BUILDARGS(
    bounds => TRect->new( ax => 0, ay => 0, bx => 50, by => 15 ),
    title  => $args1->{header},
  );
  return { %$args1, %$args2 };
}

sub BUILD {    # void (\%args)
  my ( $self, $args ) = @_;
  assert ( @_ == 2 );
  assert ( is_Object $self );
  assert ( is_HashRef $args );

  $self->{options} |= ofCentered;
  $self->{eventMask} |= evBroadcast;

  my ( $volume, $dir, $file ) = File::Spec->splitpath( $args->{path} );
  my $path = File::Spec->catpath( $volume, $dir, '' );
  $path = File::Spec->curdir()
    unless length $path;
  my $oldDir = getcwd();
  $self->{fSpec}    = $file;
  $self->{dirList}  = TStringCollection->new( limit => 50,  delta => 50 );
  $self->{fileList} = TStringCollection->new( limit => 300, delta => 300 );
  my $invalidDriveText = $TUI::StdDlg::FileDialog::invalidDriveText;
  if ( defined $oldDir ) {
    $self->{fPath} = $oldDir;
    if ( chdir $path ) {
      $self->{oldDir} = $oldDir;
      my $newDir = getcwd();
      if ( defined $newDir ) {
        $self->{fPath} = $newDir;
      }
      else {
        messageBox( $invalidDriveText, mfError | mfOKButton );
        chdir( $oldDir );
      }
    }
    else {
      messageBox( $invalidDriveText, mfError | mfOKButton );
    }
    $self->readDisk();
  }
  else {
    messageBox( $invalidDriveText, mfError | mfOKButton );
  }

  $self->{fileBox} = VScrollList->new(
    bounds         => TRect->new( ax => 1, ay => 2, bx => 17, by => 13 ),
    mark           => $TUI::StdDlg::FileDialog::filesText,
    list           => $self->{fileList},
    selectAction   => cmSelected,
    focusAction    => cmFileFocused,
    newListCommand => cmNewList,
  );
  $self->insert( $self->{fileBox} );
  $self->{dirBox} = VScrollList->new(
    bounds         => TRect->new( ax => 19, ay => 2, bx => 35, by => 13 ),
    mark           => '~D~irectories',
    list           => $self->{dirList},
    selectAction   => cmDirSelected,
    focusAction    => 0,
    newListCommand => cmNewList,
  );
  $self->insert( $self->{dirBox} );
  $self->insert( VButton->new(
    bounds  => TRect->new( ax => 37, ay => 1, bx => 49, by => 4 ),
    title   => $TUI::StdDlg::FileDialog::okText,
    command => cmOK,
    flags   => bfDefault,
  ) );
  $self->insert( VButton->new(
    bounds  => TRect->new( ax => 37, ay => 4, bx => 49, by => 7 ),
    title   => $TUI::StdDlg::FileDialog::cancelText,
    command => cmCancel,
    flags   => bfNormal,
  ) );
  $self->selectNext( false );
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

sub DEMOLISH {    # void ($in_global_destruction)
  my ( $self, $in_global_destruction ) = @_;
  assert ( @_ == 2 );
  assert ( is_Object $self );
  assert ( is_Bool $in_global_destruction );
  return if $in_global_destruction;
  my $oldDir = $self->{oldDir};
  if ( defined $oldDir ) {
    chdir( $oldDir )
      or messageBox( $TUI::StdDlg::FileDialog::invalidDriveText,
        mfError | mfOKButton );
    $self->{oldDir} = undef;
  }
  return;
}

sub selected {    # $path ()
  state $sig = signature(
    method => Object,
    pos    => [],
  );
  my ( $self ) = $sig->( @_ );
  return File::Spec->rel2abs( $self->{selFile}, $self->{fPath} );
}

sub handleEvent {    # void ($event)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $event ) = $sig->( @_ );
  $self->SUPER::handleEvent( $event );
  return unless $event->{what} == evBroadcast;

  SWITCH: for ( $event->{message}{command} ) {
    cmDirSelected == $_ and do {
      my $dir = ${ $event->{message}{infoPtr} };
      $dir =~ tr/[]//d;
      my $target = $dir =~ /^[A-Za-z]:$/
        ? $dir . '\\'
        : File::Spec->catdir( $self->{fPath}, $dir );
      my $oldDir = getcwd();
      if ( !defined $oldDir ) {
        messageBox( $TUI::StdDlg::FileDialog::invalidDriveText,
          mfError | mfOKButton );
      }
      elsif ( chdir $target ) {
        $self->{oldDir} //= $oldDir;
        my $newDir = getcwd();
        if ( !defined $newDir ) {
          messageBox( $TUI::StdDlg::FileDialog::invalidDriveText,
            mfError | mfOKButton );
        }
        else {
          my $oldPath = $self->{fPath};
          $self->{fPath} = $newDir;
          if ( $self->readDisk() ) {
            message( $self->{dirBox}, evBroadcast, cmNewList,
              $self->{dirList} );
            message( $self->{fileBox}, evBroadcast, cmNewList,
              $self->{fileList} );
            $self->clearEvent( $event );
            last;
          }
          $self->{fPath} = $oldPath;
        }
        chdir( $oldDir )
          or messageBox( $TUI::StdDlg::FileDialog::invalidDriveText,
            mfError | mfOKButton );
      }
      else {
        messageBox( $TUI::StdDlg::FileDialog::invalidDriveText,
          mfError | mfOKButton );
      }
      $self->clearEvent( $event );
      last;
    };
    cmSelected == $_ and do {
      $self->{selFile} = ${ $event->{message}{infoPtr} };
      my $selection = TEvent->new(
        what => evCommand,
        message => { command => cmOK, infoPtr => $event->{message}{infoPtr} },
      );
      $self->putEvent( $selection );
      $self->clearEvent( $event );
      last;
    };
  }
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

  unless ( length $self->{selFile} ) {
    my $viewer = $self->{fileBox}->viewer();
    if ( $viewer->list()->getCount() ) {
      $self->{selFile} = $viewer->actualField();
    }
    else {
      messageBox( $TUI::StdDlg::FileDialog::invalidFileText,
        mfError | mfOKButton );
      return false;
    }
  }
  return true;
}

sub readDisk {    # $bool ()
  state $sig = signature(
    method => Object,
    pos    => [],
  );
  my ( $self ) = $sig->( @_ );
  my $dirList = TStringCollection->new( limit => 50, delta => 50 );
  my $fileList = TStringCollection->new( limit => 300, delta => 300 );
  my $ff = ffblk->new();
  my $attrs = FA_RDONLY | FA_HIDDEN | FA_SYSTEM | FA_ARCH | FA_DIREC;
  my $pattern = File::Spec->catfile( $self->{fPath}, $self->{fSpec} );
  for ( my $res = findfirst( $pattern, $ff, $attrs );
        $res == 0; $res = findnext( $ff ) ) {
    next if $ff->ff_attrib() & ( FA_DIREC | FA_LABEL );
    $fileList->insert( $ff->ff_name() );
  }
  my $dh;
  unless ( opendir $dh, $self->{fPath} ) {
    messageBox( $TUI::StdDlg::FileDialog::invalidDriveText,
      mfError | mfOKButton );
    return false;
  }
  while ( defined( my $name = readdir $dh ) ) {
    next if $name eq '.'
      || !-d File::Spec->catdir( $self->{fPath}, $name );
    $dirList->insert( $name );
  }
  unless ( closedir $dh ) {
    messageBox( $TUI::StdDlg::FileDialog::invalidDriveText,
      mfError | mfOKButton );
    return false;
  }
  if ( $^O eq 'MSWin32' ) {
    for my $drive ( 'A' .. 'Z' ) {
      $dirList->insert( "[$drive:]" )
        if $drive lt 'C' || driveValid( $drive );
    }
  }
  $self->{dirList} = $dirList;
  $self->{fileList} = $fileList;
  return true;
}

sub write :method {    # void ($os)
 state $sig = signature(
    method => Object,
    pos    => [Object],
  );
   my ( $self, $os ) = $sig->( @_ );
  $self->SUPER::write( $os );
  $os->put( $self->{selFile}, $self->{fPath}, $self->{fSpec},
    $self->{dirBox}, $self->{fileBox} );
  return;
}

sub read :method {    # $self ($is)
 state $sig = signature(
    method => Object,
    pos    => [Object],
  );
   my ( $self, $is ) = $sig->( @_ );
  $self->SUPER::read( $is );
  $self->{selFile} = $is->get();
  $self->{fPath} = $is->get();
  $self->{fSpec} = $is->get();
  $self->{dirBox} = $is->get();
  $self->{fileBox} = $is->get();
  $self->{dirList} = $self->{dirBox}->viewer->list();
  $self->{fileList} = $self->{fileBox}->viewer->list();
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
