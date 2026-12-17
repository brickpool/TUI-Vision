package TUI::Visuals::Utils;
# ABSTRACT: Utility functions for visual components

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use Exporter 'import';
our @EXPORT_OK = qw(
  CloseInfoBox
  editFile
  FileOpen
  InfoBox
  InputBox
  selectItem
  setPalette
  MsgBox
);
our %EXPORT_TAGS = (
  all => \@EXPORT_OK,
);

use Carp ();
use List::Util qw( min max );
use Scalar::Util qw( weaken );
use TUI::toolkit;
use TUI::toolkit::Types qw(
  is_Str
  :types
);

use TUI::App::Const qw( apMonochrome );
use TUI::App::Program qw(
  $application
  $deskTop
);
use TUI::Dialogs::CheckBoxes;
use TUI::Dialogs::Const qw(
  bfDefault
  bfNormal
);
use TUI::Dialogs::Dialog;
use TUI::Dialogs::RadioButtons;
use TUI::Dialogs::StaticText;
use TUI::Dialogs::StrItem;
use TUI::MsgBox::Const qw( :mfXXXX );
use TUI::MsgBox::MsgBoxText qw( messageBox );
use TUI::Objects::Collection;
use TUI::Objects::Object;
use TUI::Objects::Rect;
use TUI::Views::Const qw(
  cmCancel
  cmNo
  cmOK
  cmYes
  maxViewWidth
);
use TUI::Views::ScrollBar;
use TUI::Visuals::Button;
use TUI::Visuals::Editor;
use TUI::Visuals::FileDialog;
use TUI::Visuals::InputLine;
use TUI::Visuals::ScrollList;
use TUI::Visuals::InfoDialog;

my $infoDialog;

my $centerLines = sub {
  my ( $text ) = @_;
  assert ( @_ == 1 );
  assert ( is_Str $text );

  return join "\n", map { "\003$_" } split /\n/, $text, -1;
};

my $wrapLines = sub {    # @lines ($text, $limit)
  my ( $text, $limit ) = @_;
  assert ( @_ == 2 );
  assert ( is_Str $text );
  assert ( $limit > 0 );

  my @lines;
  for my $line ( split /\n/, $text, -1 ) {
    while ( length( $line ) > $limit ) {
      push @lines, substr( $line, 0, $limit, '' );
    }
    push @lines, $line;
  }
  return @lines ? @lines : ('');
};

my $messageTitle = sub {    # $title ($type)
  my ( $type ) = @_;
  assert ( @_ == 1 );
  assert ( $type >= 0 );

  my @titles = (
    $TUI::MsgBox::MsgBoxText::warningText,
    $TUI::MsgBox::MsgBoxText::errorText,
    $TUI::MsgBox::MsgBoxText::informationText,
    $TUI::MsgBox::MsgBoxText::confirmText,
  );
  return $titles[ $type & 0x03 ];
};

my $messageButtons = sub {    # @buttons ()
  assert ( @_ == 0 );
  return (
    [ mfOKButton, cmOK, $TUI::MsgBox::MsgBoxText::okText ],
    [ mfCancelButton, cmCancel, $TUI::MsgBox::MsgBoxText::cancelText ],
    [ mfYesButton, cmYes, $TUI::MsgBox::MsgBoxText::yesText ],
    [ mfNoButton, cmNo, $TUI::MsgBox::MsgBoxText::noText ],
  );
};

sub editFile {    # void ($fileName, $title)
  state $sig = signature(
    pos => [Str, Str],
  );
  my ( $fileName, $title ) = $sig->( @_ );

  unless ( $application && $deskTop ) {
    Carp::carp( 'editFile requires an application and desktop' );
    return;
  }

  my $bounds = TRect->new( ax => 0, ay => 0, bx => 55, by => 18 );
  $bounds->move(
    int( ( $deskTop->{size}{x} - 55 ) / 2 ),
    int( ( $deskTop->{size}{y} - 18 ) / 2 ),
  );
  my $dialog = TDialog->new( bounds => $bounds, title => $title );
  my $scrollBar = TScrollBar->new(
    bounds => TRect->new( ax => 52, ay => 2, bx => 53, by => 13 ),
  );
  $dialog->insert( $scrollBar );
  my $editor = VEditor->new(
    bounds     => TRect->new( ax => 2, ay => 2, bx => 52, by => 13 ),
    hScrollBar => undef,
    vScrollBar => $scrollBar,
    indicator  => undef,
    fileName   => $fileName,
  );
  $dialog->insert( $editor );
  $dialog->insert(
    VButton->new(
      bounds  => TRect->new( ax => 10, ay => 14, bx => 23, by => 17 ),
      title   => '~S~ave',
      command => cmOK,
      flags   => bfNormal,
    )
  );
  $dialog->insert(
    VButton->new(
      bounds  => TRect->new( ax => 32, ay => 14, bx => 45, by => 17 ),
      title   => $TUI::MsgBox::MsgBoxText::cancelText,
      command => cmCancel,
      flags   => bfNormal,
    )
  );
  $editor->select();

  if ( !$editor->isValid() ) {
    messageBox( mfError | mfOKButton, "Could not read file: %s", $fileName );
  }
  else {
    while ( 1 ) {
      my $command = $application->execView( $dialog );
      last if $command != cmOK
        && MsgBox( 'Save changes?', mfYesButton | mfNoButton, $title ) != cmYes;
      last if $editor->saveFile();
      messageBox( mfError | mfOKButton, "Could not save file: %s", $fileName );
    }
  }
  TObject->destroy( $dialog );
  return;
}

sub FileOpen {    # $path ($path, $title)
  state $sig = signature(
    pos => [Str, Str],
  );
  my ( $path, $title ) = $sig->( @_ );

  unless ( $application ) {
    Carp::carp( 'FileOpen requires an application' );
    return '';
  }

  my $dialog = VFileDialog->new( path => $path, header => $title );
  my $result = '';
  if ( $application->execView( $dialog ) != cmCancel ) {
    $result = $dialog->selected();
  }
  TObject->destroy( $dialog );
  return $result;
}

sub selectItem {    # $index ($message, $title, $label, $items)
  state $sig = signature(
    pos => [Str, Str, Str, CodeRef],
  );
  my ( $message, $title, $label, $items ) = $sig->( @_ );

  return 0 unless $application && $deskTop;

  my $collection = TCollection->new( limit => 20, delta => 200 );
  my $maxItemLength = length $label;
  for ( my $index = 1; ; ++$index ) {
    my $item = $items->( $index );
    unless ( is_Str $item ) {
      messageBox( 'selectItem callback must return a string', 
        mfError | mfOKButton );
      return 0;
    }
    last unless length $item;
    $collection->insert( $item );
    $maxItemLength = max( length $item, $maxItemLength );
  }

  my @lines = split /\n/, $message, -1;
  @lines = ('') unless @lines;
  my $maxLineLength = max(
    30, 
    $maxItemLength + 21, 
    map { length } ( @lines, $title )
  );

  my $width = $maxLineLength + 4;
  my $height = @lines + 13;

  my $bounds = TRect->new( ax => 0, ay => 0, bx => $width, by => $height );
  $bounds->move(
    int( ( $deskTop->{size}{x} - $width ) / 2 ),
    int( ( $deskTop->{size}{y} - $height ) / 2 ),
  );

  my $dialog = TDialog->new( bounds => $bounds, title => $title );
  $dialog->insert(
    TStaticText->new(
      bounds => TRect->new( ax => 1, ay => 2, bx => $width - 1,
        by => @lines + 2 ),
      text => &$centerLines( $message ),
    )
  );
  my $list = VScrollList->new(
    bounds => TRect->new( ax => 3, ay => @lines + 3, bx => $width - 15,
      by => $height - 2 ),
    mark           => $label,
    list           => $collection,
    selectAction   => cmOK,
    focusAction    => 0,
    newListCommand => 0,
  );
  $dialog->insert( $list );
  $dialog->insert(
    VButton->new(
      bounds => TRect->new( ax => $width - 13, ay => @lines + 4,
        bx => $width - 3, by => @lines + 7 ),
      title   => $TUI::MsgBox::MsgBoxText::okText,
      command => cmOK,
      flags   => bfDefault,
    )
  );
  $dialog->insert(
    VButton->new(
      bounds => TRect->new( ax => $width - 13, ay => @lines + 8,
        bx => $width - 3, by => @lines + 11 ),
      title   => $TUI::MsgBox::MsgBoxText::cancelText,
      command => cmCancel,
      flags   => bfNormal,
    )
  );
  $list->select();

  my $result = 0;
  if ( $application->execView( $dialog ) != cmCancel
    && $collection->getCount()
  ) {
    $result = $list->viewer->actualItem + 1;
  }
  TObject->destroy( $dialog );
  return $result;
}

sub setPalette {    # void (\$palette, \$showMarkers)
  state $sig = signature(
    pos => [
      ScalarRef[PositiveOrZeroInt], 
      ScalarRef[Bool]
    ],
  );
  my ( $palette, $showMarkers ) = $sig->( @_ );
  assert ( $$palette <= apMonochrome );

  return unless $application && $deskTop;

  my $width  = 34;
  my $height = 13;

  my $bounds = TRect->new( ax => 0, ay => 0, bx => $width, by => $height );
  $bounds->move(
    int( ( $deskTop->{size}{x} - $width ) / 2 ),
    int( ( $deskTop->{size}{y} - $height ) / 2 ),
  );

  my $dialog = TDialog->new( bounds => $bounds, title => 'Color options' );
  my $palettes = TRadioButtons->new(
    bounds  => TRect->new( ax => 3, ay => 2, bx => 31, by => 5 ),
    strings => TSItem->new( value => '~C~olor', 
      next  => TSItem->new( value => '~B~lack and white', 
      next  => TSItem->new( value => '~M~onochrome', 
      next  => undef ))),
  );
  $palettes->setData( [$$palette] );
  $dialog->insert( $palettes );

  my $markers = TCheckBoxes->new(
    bounds  => TRect->new( ax => 3, ay => 6, bx => 31, by => 7 ),
    strings => TSItem->new( value => 'Show mar~k~ers', next => undef ),
  );
  $markers->setData( [$$showMarkers ? 1 : 0] );
  $dialog->insert( $markers );
  $dialog->insert(
    VButton->new(
      bounds  => TRect->new( ax => 12, ay => 9, bx => 22, by => 12 ),
      title   => $TUI::MsgBox::MsgBoxText::okText,
      command => cmOK,
      flags   => bfDefault,
    )
  );
  $dialog->selectNext( false );

  if ( $application->execView( $dialog ) != cmCancel ) {
    my ( @paletteData, @markerData );
    $palettes->getData( \@paletteData );
    $markers->getData( \@markerData );
    $$palette = $paletteData[0];
    $$showMarkers = $markerData[0] & 1 ? true : false;
  }
  return;
}

sub MsgBox {    # $command ($prompt, |$type, |$title)
  state $sig = signature(
    pos => [
      Str,
      PositiveOrZeroInt, { optional => 1 },
      Str, { optional => 1 },
    ],
  );
  my ( $prompt, $type, $title ) = $sig->( @_ );
  return cmCancel unless $application && $deskTop;

  $title //= defined $type ? $messageTitle->( $type ) : '';
  $type  //= mfOKButton;

  my @buttons  = $messageButtons->();
  my @selected = grep { $type & $_->[0] } @buttons;
  @selected = grep { $_->[0] == mfOKButton } @buttons unless @selected;

  my $lineLimit = min( maxViewWidth, $deskTop->{size}{x} - 4 );
  $lineLimit -= $lineLimit % 2;

  my @lines         = $wrapLines->( $prompt, $lineLimit );
  my $maxLineLength = max( 10, map { length } @lines );
  $maxLineLength += $maxLineLength % 2;

  my $minWidth = @selected * 12 + 2;
  my $width    = max( $maxLineLength + 4, $minWidth );
  my $height   = @lines + 7;
  if ( $width > $deskTop->{size}{x} || $height > $deskTop->{size}{y} ) {
    Carp::carp( 'MsgBox requires more desktop space' );
    return cmCancel;
  }

  my $buttonX = int( ( $width - ( @selected * 12 - 2 ) ) / 2 );
  my $bounds = TRect->new( ax => 0, ay => 0, bx => $width, by => $height );

  $bounds->move(
    int( ( $deskTop->{size}{x} - $width ) / 2 ),
    int( ( $deskTop->{size}{y} - $height ) / 2 ),
  );

  my $dialog = TDialog->new( bounds => $bounds, title => $title );
  for my $index ( 0 .. $#lines ) {
    $dialog->insert(
      TStaticText->new(
        bounds => TRect->new(
          ax => 1,
          ay => $index + 2,
          bx => $width - 1,
          by => $index + 3,
        ),
        text => &$centerLines( $lines[$index] ),
      )
    );
  }
  for my $index ( 0 .. $#selected ) {
    my ( undef, $command, $buttonTitle ) = @{ $selected[$index] };
    my $x = $buttonX + $index * 12;
    $dialog->insert(
      VButton->new(
        bounds => TRect->new(
          ax => $x,
          ay => $height - 4,
          bx => $x + 10,
          by => $height - 1,
        ),
        title   => $buttonTitle,
        command => $command,
        flags   => $index == 0 ? bfDefault : bfNormal,
      )
    );
  }
  $dialog->selectNext( false );

  my $command = $application->execView( $dialog );
  TObject->destroy( $dialog );
  return $command;
}

sub InfoBox {    # void ($prompt, |$type, |$title)
  state $sig = signature(
    pos => [
      Str,
      PositiveOrZeroInt, { optional => 1 },
      Str, { optional => 1 },
    ],
  );
  my ( $prompt, $type, $title ) = $sig->( @_ );
  return if $infoDialog && $infoDialog->{owner};
  return unless $deskTop;

  $title //= $type ? $messageTitle->( $type ) : '';

  my @buttons = $messageButtons->();
  my @selected = defined $type ? grep { $type & $_->[0] } @buttons : ();

  my $lineLimit = min( maxViewWidth, $deskTop->{size}{x} - 4 );
  $lineLimit -= $lineLimit % 2;

  my @lines = $wrapLines->( $prompt, $lineLimit );
  my $maxLineLength = max( 10, map { length } @lines );
  $maxLineLength += $maxLineLength % 2;

  my $minWidth = @selected * 12 + 2;
  my $width  = max( $maxLineLength + 4, $minWidth );
  my $height = @lines + ( @selected ? 7 : 4 );
  if ( $width > $deskTop->{size}{x} || $height > $deskTop->{size}{y} ) {
    Carp::carp( 'InfoBox requires more desktop space' );
    return;
  }

  my $bounds = TRect->new( ax => 0, ay => 0, bx => $width, by => $height );
  $bounds->move(
    int( ( $deskTop->{size}{x} - $width ) / 2 ),
    int( ( $deskTop->{size}{y} - $height ) / 2 ),
  );

  my $dialog = VInfoDialog->new(
    bounds => $bounds,
    title  => $title,
  );
  for my $index ( 0 .. $#lines ) {
    $dialog->insert(
      TStaticText->new(
        bounds => TRect->new(
          ax => 1,
          ay => $index + 2,
          bx => $width - 1,
          by => $index + 3,
        ),
        text => &$centerLines( $lines[$index] ),
      )
    );
  }
  my $buttonX = int( ( $width - ( @selected * 12 - 2 ) ) / 2 );
  for my $index ( 0 .. $#selected ) {
    my ( undef, $command, $buttonTitle ) = @{ $selected[$index] };
    my $x = $buttonX + $index * 12;
    $dialog->insert(
      VButton->new(
        bounds => TRect->new(
          ax => $x,
          ay => $height - 4,
          bx => $x + 10,
          by => $height - 1,
        ),
        title   => $buttonTitle,
        command => $command,
        flags   => $index == 0 ? bfDefault : bfNormal,
      )
    );
  }
  $dialog->selectNext( false ) if @selected;
  $deskTop->insert( $dialog );
  weaken( $infoDialog = $dialog );
  return;
}

sub CloseInfoBox {    # void ()
  state $sig = signature(
    pos => [],
  );
  $sig->( @_ );
  TObject->destroy( $infoDialog )
    if $infoDialog && $infoDialog->{owner};
  undef $infoDialog;
  return;
}

sub InputBox {    # $text ($prompt, |$title, |$default, |$xpos, |$ypos)
  state $sig = signature(
    pos => [
      Str,
      Str, { optional => 1 },
      Str, { optional => 1 },
      Int, { optional => 1 },
      Int, { optional => 1 },
    ],
  );
  my ( $prompt, $title, $default, $xpos, $ypos ) = $sig->( @_ );
  return '' unless $application && $deskTop;

  $title   //= '';
  $default //= '';

  my $lineLimit = min( maxViewWidth, $deskTop->{size}{x} - 4 );
  $lineLimit -= $lineLimit % 2;
  my @lines = $wrapLines->( $prompt, $lineLimit );

  my $maxLineLength = max( 26, map { length } @lines );
  $maxLineLength += $maxLineLength % 2;

  my $width   = $maxLineLength + 4;
  my $height  = @lines + 9;
  if ( $width > $deskTop->{size}{x} || $height > $deskTop->{size}{y} ) {
    Carp::carp( 'InputBox requires more desktop space' );
    return;
  }

  my $buttonX = int( ( $width - 22 ) / 2 );
  my $bounds  = TRect->new( ax => 0, ay => 0, bx => $width, by => $height );

  $bounds->move(
    defined $xpos ? $xpos : int( ( $deskTop->{size}{x} - $width ) / 2 ),
    defined $ypos ? $ypos : int( ( $deskTop->{size}{y} - $height ) / 3 ),
  );

  my $dialog = TDialog->new( bounds => $bounds, title => $title );
  for my $index ( 0 .. $#lines ) {
    $dialog->insert(
      TStaticText->new(
        bounds => TRect->new(
          ax => 1,
          ay => $index + 2,
          bx => $width - 1,
          by => $index + 3,
        ),
        text => &$centerLines( $lines[$index] ),
      )
    );
  }
  my $input = VInputLine->new(
    bounds => TRect->new(
      ax => 2,
      ay => $height - 7,
      bx => $width - 2,
      by => $height - 5,
    ),
    maxLen => max( length( $default ), 1024 ),
    label  => '',
  );
  $input->setData( [$default] );
  $dialog->insert( $input );
  $dialog->insert(
    VButton->new(
      bounds => TRect->new(
        ax => $buttonX,
        ay => $height - 4,
        bx => $buttonX + 10,
        by => $height - 1,
      ),
      title   => $TUI::MsgBox::MsgBoxText::okText,
      command => cmOK,
      flags   => bfDefault,
    )
  );
  $dialog->insert(
    VButton->new(
      bounds => TRect->new(
        ax => $buttonX + 12,
        ay => $height - 4,
        bx => $buttonX + 22,
        by => $height - 1,
      ),
      title   => $TUI::MsgBox::MsgBoxText::cancelText,
      command => cmCancel,
      flags   => bfNormal,
    )
  );
  $input->select();

  my $command = $application->execView( $dialog );
  my $result = '';
  if ( $command != cmCancel ) {
    my @data;
    $input->getData( \@data );
    $result = $data[0];
  }

  TObject->destroy( $dialog );
  return $result;
}

1;
