use strict;
use warnings;

use Test::More;

use Cwd qw( getcwd );
use File::Spec;
use File::Temp qw( tempdir );

BEGIN {
  use_ok 'TUI::Drivers::Const', qw( evBroadcast );
  use_ok 'TUI::Drivers::Event';
  use_ok 'TUI::MsgBox::Const', qw( :mfXXXX );
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Views::Group';
  use_ok 'TUI::Views::Const', qw( :cmXXXX );
  use_ok 'TUI::Visuals::Const', qw( cmSelected );
  use_ok 'TUI::Visuals::Utils', qw(
    CloseInfoBox TextBox FileOpen InfoBox InputBox MsgBox ListBox
    ColorPalette
  );
}

BEGIN {
  package Local::App;
  our $returnCode = 0;
  our $edit;
  our $interact;
  our @commands;

  sub new { bless {}, shift }
  sub execView {
    my ( $self, $dialog ) = @_;
    $interact->( $dialog ) if $interact;
    $dialog->current()->setData( [$edit] ) if defined $edit;
    return shift @commands if @commands;
    return $returnCode;
  }
}

BEGIN {
  package Local::InfoDesktop;
  BEGIN {
    Test::More::use_ok 'TUI::toolkit';
    Test::More::use_ok 'TUI::Views::Group';
  }
  extends TGroup;
  our @events;

  sub putEvent {
    my ( $self, $event ) = @_;
    push @events, $event->clone();
    return;
  }
}

$TUI::App::Program::application = Local::App->new();
$TUI::App::Program::deskTop = bless { 
  size => { x => 100, y => 40 } 
} => 'Test::DeskTop';

subtest 'MsgBox' => sub {
  local $Local::App::returnCode = cmOK;
  local $Local::App::interact = sub {
    my ( $dialog ) = @_;
    is( $dialog->title, '', 'default title is empty' );
    my @buttons;
    $dialog->forEach( sub {
      push @buttons, $_[0] if $_[0]->isa( 'TUI::Visuals::Button' );
    } );
    is_deeply( [ map { $_->command } @buttons ], [cmOK],
      'default type displays only OK' );
  };
  is( MsgBox( 'Message' ), cmOK, 'default MsgBox returns OK' );

  $Local::App::returnCode = cmNo;
  $Local::App::interact = sub {
    my ( $dialog ) = @_;
    is( $dialog->title, 'Question', 'explicit title takes precedence' );
    my ( @buttons, @text );
    $dialog->forEach( sub {
      my ( $view ) = @_;
      push @buttons, $view if $view->isa( 'TUI::Visuals::Button' );
      if ( $view->isa( 'TUI::Dialogs::StaticText' ) ) {
        my $line;
        $view->getText( \$line );
        push @text, substr( $line, 1 );
      }
    } );
    is_deeply( [ sort { $a <=> $b } map { $_->command } @buttons ],
      [ sort { $a <=> $b } ( cmYes, cmNo, cmCancel ) ],
      'type selects the requested buttons' );
    is_deeply( [ reverse @text ], [ 'First line', 'Second line' ],
      'prompt line breaks are preserved' );
  };
  is( MsgBox( "First line\nSecond line",
      mfConfirmation | mfYesNoCancel, 'Question' ), cmNo,
    'MsgBox returns the selected command' );

  $Local::App::returnCode = cmOK;
  $Local::App::interact = sub {
    my ( $dialog ) = @_;
    is( $dialog->title, $TUI::MsgBox::MsgBoxText::errorText,
      'type supplies the title when omitted' );
    my @buttons;
    $dialog->forEach( sub {
      push @buttons, $_[0]->command if $_[0]->isa( 'TUI::Visuals::Button' );
    } );
    is_deeply( \@buttons, [cmOK], 'a type without buttons defaults to OK' );
  };
  MsgBox( 'Error', mfError );

  my $prompt = 'x' x 1024;
  local $TUI::App::Program::deskTop->{size}{x} = 81;
  local $TUI::App::Program::deskTop->{size}{y} = 23;
  $Local::App::interact = sub {
    my ( $dialog ) = @_;
    my @text;
    $dialog->forEach( sub {
      my ( $view ) = @_;
      if ( $view->isa( 'TUI::Dialogs::StaticText' ) ) {
        my $line;
        $view->getText( \$line );
        push @text, substr( $line, 1 );
      }
    } );
    is( join( '', reverse @text ), $prompt, 'long prompt is not truncated' );
  };
  is( MsgBox( $prompt ), cmOK, 'long prompt can be displayed' );

  my $warning = '';
  local $SIG{__WARN__} = sub { $warning .= shift };
  is( MsgBox( "Line\n" x 40 ), cmCancel,
    'MsgBox returns Cancel when the dialog cannot fit' );
  like( $warning, qr/MsgBox requires more desktop space/,
    'MsgBox warns when the desktop is too small' );
};

subtest 'InfoBox and CloseInfoBox' => sub {
  my $previousDesktop = $TUI::App::Program::deskTop;
  my $desktop = Local::InfoDesktop->new(
    bounds => TRect->new( ax => 0, ay => 0, bx => 80, by => 25 ),
  );
  $TUI::App::Program::deskTop = $desktop;
  my $execCount = 0;
  local $Local::App::interact = sub { ++$execCount };
  InfoBox( 'Working...', mfInformation | mfYesNoCancel | mfOKButton, 'Status' );
  my $message = $desktop->first();
  my @buttons;
  $message->forEach( sub {
    push @buttons, $_[0] if $_[0]->isa( 'TUI::Dialogs::Button' );
  } );
  is_deeply( [ sort { $a <=> $b } map { $_->command } @buttons ],
    [ sort { $a <=> $b } ( cmOK, cmYes, cmCancel, cmNo ) ],
    'all requested buttons are displayed' );
  is( $execCount, 0, 'InfoBox does not execute a modal dialog' );
  InfoBox( 'Another message', mfError, 'Other' );
  is( $desktop->first(), $message, 'a second message is ignored' );

  @Local::InfoDesktop::events = ();
  my $default = TEvent->new(
    what => evBroadcast, message => { command => cmDefault },
  );
  $message->handleEvent( $default );
  my $event = shift @Local::InfoDesktop::events;
  is( $event->{message}{command}, cmOK, 'default button posts its command' );
  $desktop->handleEvent( $event );
  ok( !$desktop->first(), 'button closes the InfoBox' );

  InfoBox( 'Again', mfYesButton | mfCancelButton );
  @buttons = ();
  $desktop->first()->forEach( sub {
    push @buttons, $_[0]->command if $_[0]->isa( 'TUI::Dialogs::Button' );
  } );
  is_deeply( [ sort { $a <=> $b } @buttons ],
    [ sort { $a <=> $b } ( cmYes, cmCancel ) ],
    'only buttons selected by flags are displayed' );
  CloseInfoBox();
  ok( !$desktop->first(), 'CloseInfoBox removes the message' );
  $TUI::App::Program::deskTop = $previousDesktop;
};

subtest 'InputBox' => sub {
  local $Local::App::returnCode = cmOK;
  local $Local::App::edit;
  is( InputBox( 'Enter a name', 'Input', 'Example' ), 'Example',
    'InputBox returns the preset on OK' );

  $Local::App::edit = 'Changed';
  is( InputBox( 'Enter a name', 'Input', 'Example' ), 'Changed',
    'InputBox returns the edited text on OK' );

  $Local::App::returnCode = cmCancel;
  is( InputBox( 'Enter a name', 'Input', 'Example' ), '',
    'InputBox returns an empty string on cancel' );
};

subtest 'ColorPalette' => sub {
  my ( $palette, $cancel ) = ( 0, 0 );
  local $TUI::Views::View::showMarkers = 1;
  local $Local::App::returnCode = cmOK;
  local $Local::App::interact = sub {
    my ( $dialog ) = @_;
    $dialog->forEach( sub {
      my ( $view ) = @_;
      if ( $view->isa( 'TUI::Dialogs::RadioButtons' ) ) {
        ok( $view->mark( $palette ), 'current palette is selected' );
        $view->setData( [2] );
      }
    } );
  };
  ColorPalette( \$palette, \$cancel );
  is( $palette, 2, 'ColorPalette returns the chosen palette on OK' );
  ok( !$cancel, 'cancel flag is false on OK' );
  ok( $TUI::Views::View::showMarkers, 'ColorPalette preserves showMarkers' );

  $Local::App::returnCode = cmCancel;
  $Local::App::interact = sub {
    my ( $dialog ) = @_;
    $dialog->forEach( sub {
      my ( $view ) = @_;
      $view->setData( [0] )
        if $view->isa( 'TUI::Dialogs::RadioButtons' );
    } );
  };
  ColorPalette( \$palette, \$cancel );
  is( $palette, 2, 'ColorPalette preserves the palette on cancel' );
  ok( $cancel, 'cancel flag is true on cancel' );
  ok( $TUI::Views::View::showMarkers, 'cancel also preserves showMarkers' );

  $Local::App::returnCode = cmOK;
  ColorPalette( \$palette, \$cancel );
  is( $palette, 0, 'ColorPalette can select the color palette' );
  ok( !$cancel, 'cancel flag is false after selecting a palette' );
};

subtest 'ListBox' => sub {
  my @items = ( 'Zulu', 'Alpha', 'Zulu', '0' );
  my @requested;
  my $items = sub {
    my ( $index ) = @_;
    push @requested, $index;
    return $index <= @items ? $items[ $index - 1 ] : '';
  };
  local $Local::App::interact = sub {
    my ( $dialog ) = @_;
    my $list = $dialog->firstThat(
      sub { $_[0]->isa( 'TUI::Visuals::ScrollList' ) }
    );
    is( $list->viewer->actualField, 'Zulu',
      'ListBox preserves the original item order' );
    $list->setData( [3] );
    is( $list->viewer->actualField, '0', 'ListBox accepts zero as text' );
    $list->setData( [2] );
    is( $list->viewer->actualField, 'Zulu',
      'ListBox preserves duplicate items' );
  };
  local $Local::App::returnCode = cmOK;
  is( ListBox( 'Choose', 'Items', 'List:', $items ), 3,
    'ListBox returns the one-based selected index' );
  is_deeply( \@requested, [1 .. 5],
    'ListBox requests items until the empty string' );
  $Local::App::interact = undef;
  $Local::App::returnCode = cmCancel;
  is( ListBox( 'Choose', 'Items', 'List:', $items ), 0,
    'ListBox returns zero on cancel' );
  $Local::App::returnCode = cmOK;
  is( ListBox( 'Choose', 'Items', 'List:', sub { '' } ), 0,
    'ListBox returns zero for an empty list' );
};

subtest 'TextBox' => sub {
  my $editorDir = tempdir( CLEANUP => 1 );
  my $editorFile = File::Spec->catfile( $editorDir, 'editor.txt' );
  my $writeEditorFile = sub {
    open my $fh, '>:raw', $editorFile or die "open $editorFile: $!";
    print {$fh} 'original' or die "write $editorFile: $!";
    close $fh or die "close $editorFile: $!";
  };
  my $readEditorFile = sub {
    open my $fh, '<:raw', $editorFile or die "open $editorFile: $!";
    local $/;
    my $text = <$fh>;
    close $fh or die "close $editorFile: $!";
    return $text;
  };
  my @confirmationButtons;
  local $Local::App::interact = sub {
    my ( $dialog ) = @_;
    my $editor = $dialog->firstThat(
      sub { $_[0]->isa( 'TUI::Visuals::TextBox' ) }
    );
    if ( $editor ) {
      $editor->insertText( 'new ', 4, 0 );
    }
    else {
      @confirmationButtons = ();
      $dialog->forEach( sub {
        push @confirmationButtons, $_[0]->command
          if $_[0]->isa( 'TUI::Visuals::Button' );
      } );
    }
  };
  local $Local::App::returnCode = cmNo;
  local @Local::App::commands = ( cmOK );
  $writeEditorFile->();
  TextBox( $editorFile, 'Editor' );
  is( $readEditorFile->(), 'new original', 'TextBox saves on OK' );

  $writeEditorFile->();
  @Local::App::commands = ( cmCancel, cmNo );
  TextBox( $editorFile, 'Editor' );
  is( $readEditorFile->(), 'original', 'TextBox discards after No' );
  is_deeply( [ reverse @confirmationButtons ], [cmYes, cmNo],
    'TextBox asks with Yes and No buttons' );

  @Local::App::commands = ( cmCancel, cmYes );
  TextBox( $editorFile, 'Editor' );
  is( $readEditorFile->(), 'new original', 'TextBox saves after Yes' );

  my $editorOpenCount = 0;
  $Local::App::interact = sub {
    my ( $dialog ) = @_;
    ++$editorOpenCount if $dialog->firstThat(
      sub { $_[0]->isa( 'TUI::Visuals::TextBox' ) }
    );
  };
  @Local::App::commands = ( cmOK, cmOK, cmCancel, cmNo );
  TextBox( File::Spec->catfile( $editorDir, 'missing', 'file.txt' ),
    'Editor' );
  is( $editorOpenCount, 2, 'TextBox reopens the editor after a save error' );
};

subtest 'FileOpen' => sub {
  my $originalDir = getcwd();
  my $dir = tempdir( CLEANUP => 1 );
  my $mask = File::Spec->catfile( $dir, '*.txt' );
  my $filename = 'example.txt';
  my $selected = File::Spec->catfile( $dir, $filename );
  open my $fh, '>', $selected or die "open $selected: $!";
  close $fh or die "close $selected: $!";

  local $Local::App::interact = sub {
    my ( $dialog ) = @_;
    isa_ok( $dialog, 'TUI::Visuals::FileSelect' );
    my $event = TEvent->new(
      what => evBroadcast,
      message => { command => cmSelected, infoPtr => \$filename },
    );
    $dialog->handleEvent( $event );
  };
  local $Local::App::returnCode = cmOK;
  is( FileOpen( $mask, 'Files' ), $selected,
    'FileOpen returns the selected path' );
  is( getcwd(), $originalDir, 'FileOpen restores the working directory' );
  $Local::App::returnCode = cmCancel;
  is( FileOpen( $mask, 'Files' ), '', 'FileOpen returns empty on cancel' );
  is( getcwd(), $originalDir, 'FileOpen restores the directory on cancel' );
};

done_testing();
