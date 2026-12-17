use strict;
use warnings;

package TVisualsDemo;

use File::Spec;
use File::Temp qw( tempdir );
use TUI::Vision;
use TUI::Visuals;

extends TApplication;

my $editorDir = tempdir( CLEANUP => 1 );

use constant {
  cmShowMessageDemo => 1000,
  cmYesNoDemo       => 1001,
  cmGetInputDemo    => 1002,
  cmShowInfoDemo    => 1003,
  cmCloseInfoDemo   => 1004,
  cmSetPaletteDemo  => 1005,
  cmFileOpenDemo    => 1006,
  cmSelectItemDemo  => 1008,
  cmEditFileDemo    => 1009,
};

sub BUILDARGS {
  return {
    %{ shift->SUPER::BUILDARGS() },
    bounds => new_TRect( 0, 0, 80, 25 ),
  };
}

sub showMessageDemo {
  # MsgBox($prompt, $type, $title) returns the selected command.
  # The type and title are optional; type defaults to mfOKButton.
  MsgBox(
    "This message is displayed in a popup dialog.\n" .
    "It stays open until you press OK.",
    mfOKButton,
    'Message',
  );
  return;
}

sub showInfoDemo {
  # InfoBox($prompt, $type, $title) remains open without blocking.
  # Button flags select buttons that close the InfoBox.
  InfoBox(
    "This message stays open.\n" .
    "Close it with OK or from the menu.",
    mfInformation | mfOKButton,
  );
  return;
}

sub yesNoDemo {
  my $answer = MsgBox(
    "This is a Yes/No dialog.\n" .
    "Please answer the question.",
    mfYesButton | mfNoButton,
    'Yes/No',
  );
  if ( $answer == cmYes ) {
    MsgBox( 'You answered yes.', mfOKButton, 'Response' );
  }
  else {
    MsgBox( 'You did not answer yes.', mfOKButton, 'Response' );
  }
  return;
}

sub getInputDemo {
  # InputBox($prompt, $title, $default, $xpos, $ypos)
  # Only the prompt is required; coordinates must be supplied as a pair.
  # Cancel returns an empty string, as does accepting an empty input.
  my $name = InputBox(
    "Enter a file name,\n" .
    "or accept the suggested name.",
    'Save',
    'example.txt',
  );
  MsgBox( "You selected:\n$name", mfOKButton, 'File' ) if length $name;
  return;
}

sub fileOpenDemo {
  my $file = FileOpen( '*.*', 'Open' );
  MsgBox( "You selected:\n$file", mfOKButton, 'File' ) if length $file;
  return;
}

sub selectItemDemo {
  my @items = map { "Item $_" } 1 .. 49;
  my $index = selectItem(
    'Choose an item from the list',
    'Select item',
    '~I~tems:',
    sub { $_[0] <= @items ? $items[ $_[0] - 1 ] : '' },
  );
  MsgBox( "You selected:\n$items[ $index - 1 ]", mfOKButton, 'Selection' )
    if $index;
  return;
}

sub editFileDemo {
  my $file = File::Spec->catfile( $editorDir, 'example.txt' );
  editFile( $file, 'Edit file' );
  return;
}

sub handleEvent {
  my ( $self, $event ) = @_;
  $self->SUPER::handleEvent( $event );

  if ( $event->{what} == evCommand ) {
    SWITCH: for ( $event->{message}{command} ) {
      cmShowMessageDemo == $_ and do {
        $self->showMessageDemo();
        last;
      };

      cmYesNoDemo == $_ and do {
        $self->yesNoDemo();
        last;
      };

      cmGetInputDemo == $_ and do {
        $self->getInputDemo();
        last;
      };

      cmShowInfoDemo == $_ and do {
        $self->showInfoDemo();
        last;
      };

      cmCloseInfoDemo == $_ and do {
        CloseInfoBox();
        last;
      };

      cmSetPaletteDemo == $_ and do {
        setPalette(
          \$TUI::App::Program::appPalette,
          \$TUI::Views::View::showMarkers,
        );
        $self->setState( sfExposed, false );
        $self->setState( sfExposed, true );
        $self->redraw();
        last;
      };

      cmFileOpenDemo == $_ and do {
        $self->fileOpenDemo();
        last;
      };

      cmSelectItemDemo == $_ and do {
        $self->selectItemDemo();
        last;
      };

      cmEditFileDemo == $_ and do {
        $self->editFileDemo();
        last;
      };

      DEFAULT: {
        return;
      }
      $self->clearEvent( $event );
    }
  }
  return;
}

sub initMenuBar {
  my ( $class, $bounds ) = @_;
  $bounds->{b}{y} = $bounds->{a}{y} + 1;
  return new_TMenuBar(
    $bounds,
    new_TSubMenu( '~F~ile', kbNoKey ) +
      new_TMenuItem( 'Open ~f~ile...', cmFileOpenDemo, kbNoKey ) +
      newLine() +
      new_TMenuItem( 'E~x~it', cmQuit, kbAltX ) +
    new_TSubMenu( '~W~indow', kbNoKey ) +
      new_TMenuItem( '~E~dit file...', cmEditFileDemo, kbNoKey ) +
      newLine() +
      new_TMenuItem( '~Y~es/No...', cmYesNoDemo, kbNoKey ) +
      new_TMenuItem( '~M~essage...', cmShowMessageDemo, kbNoKey ) +
      newLine() +
      new_TMenuItem( '~I~nfo message', cmShowInfoDemo, kbNoKey ) +
      new_TMenuItem( '~C~lose message', cmCloseInfoDemo, kbNoKey ) +
      newLine() +
      new_TMenuItem( 'In~p~ut...', cmGetInputDemo, kbNoKey ) +
      new_TMenuItem( '~S~elect item...', cmSelectItemDemo, kbNoKey ) +
    new_TSubMenu( '~E~xtra', kbNoKey ) +
      new_TMenuItem( '~P~alette...', cmSetPaletteDemo, kbNoKey )
  );
}

sub initStatusLine {
  my ( $class, $bounds ) = @_;
  $bounds->{a}{y} = $bounds->{b}{y} - 1;
  return new_TStatusLine(
    $bounds,
    new_TStatusDef( 0, 0xFFFF ) +
      new_TStatusItem( '~Alt-X~ Exit', kbAltX, cmQuit ) +
      new_TStatusItem( '', kbF10, cmMenu )
  );
}

package main;

my $app = TVisualsDemo->new();
$app->run();
