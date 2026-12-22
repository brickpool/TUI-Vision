=pod

=head1 NAME

Demonstrate the three VComboBox styles.

=head1 DESCRIPTION

Open the dialog from the File menu. It contains an editable drop-down,
an editable combo box with a permanently visible list, and a read-only
drop-down list.

=cut

use strict;
use warnings;

use Test::More;
use Test::Exception;

use constant ManualTestsEnabled => exists($ENV{MANUAL_TESTS})
                                && !$ENV{AUTOMATED_TESTING}
                                && !$ENV{NONINTERACTIVE_TESTING};

BEGIN {
  use_ok 'TUI::App';
  use_ok 'TUI::Objects';
  use_ok 'TUI::Drivers';
  use_ok 'TUI::Views';
  use_ok 'TUI::Menus';
  use_ok 'TUI::Dialogs';
  use_ok 'TUI::Visuals';
  use_ok 'TUI::toolkit';
}

BEGIN {
  package TComboBoxDemo;

  use TUI::App;
  use TUI::Objects;
  use TUI::Drivers;
  use TUI::Views;
  use TUI::Menus;
  use TUI::Dialogs;
  use TUI::Visuals;
  use TUI::toolkit;

  use constant {
    cmComboBoxDemo => 1001,
  };

  extends TApplication;

  sub BUILDARGS {
    my $args = shift->SUPER::BUILDARGS( @_ ) || return;
    $args->{bounds} = new_TRect( 0, 0, 80, 25 );
    return $args;
  }

  sub initMenuBar {
    my ( $class, $bounds ) = @_;
    $bounds->{b}{y} = $bounds->{a}{y} + 1;
    return new_TMenuBar(
      $bounds,
      new_TSubMenu( '~F~ile', hcNoContext )
        + new_TMenuItem( '~C~ombo box demo', cmComboBoxDemo,
          kbNoKey, hcNoContext )
        + newLine
        + new_TMenuItem( 'E~x~it', cmQuit, kbAltX, hcNoContext, 'Alt-X' )
    );
  }

  sub handleEvent {
    my ( $self, $event ) = @_;
    $self->SUPER::handleEvent( $event );
    return unless $event->{what} == evCommand;

    if ( $event->{message}{command} == cmComboBoxDemo ) {
      my $dialog = new_TDialog(
        new_TRect( 12, 2, 68, 22 ), 'Combo box styles',
      );
      my $combo;

      $dialog->insert( new_TStaticText(
        new_TRect( 2, 2, 23, 3 ), 'Editable drop-down:',
      ) );
      $combo = new_VComboBox( new_TRect( 24, 2, 53, 3 ), 0 );
      $combo->sorted( 1 );
      $combo->addItem( 'Red' );
      $combo->addItem( 'amber' );
      $combo->addItem( 'Blue' );
      $combo->listIndex( 0 );
      $dialog->insert( $combo );

      $dialog->insert( new_TStaticText(
        new_TRect( 2, 5, 23, 6 ), 'Editable visible list:',
      ) );
      $combo = new_VComboBox( new_TRect( 24, 5, 53, 12 ), 1 );
      $combo->addItem( 'Perl' );
      $combo->addItem( 'Python' );
      $combo->addItem( 'Ruby' );
      $combo->addItem( 'TUI::Vision' );
      $combo->listIndex( 0 );
      $dialog->insert( $combo );

      $dialog->insert( new_TStaticText(
        new_TRect( 2, 14, 23, 15 ), 'Read-only drop-down:',
      ) );
      $combo = new_VComboBox( new_TRect( 24, 14, 53, 15 ), 2 );
      $combo->addItem( 'Small' );
      $combo->addItem( 'Medium' );
      $combo->addItem( 'Large' );
      $combo->listIndex( 1 );
      $dialog->insert( $combo );

      $dialog->insert( new_TButton(
        new_TRect( 12, 17, 22, 19 ), '~O~K', cmOK, bfDefault,
      ) );
      $dialog->insert( new_TButton(
        new_TRect( 25, 17, 37, 19 ), '~C~ancel', cmCancel, bfNormal,
      ) );

      $deskTop->execView( $dialog );
      $dialog = undef;
    }

    $self->clearEvent( $event );
    return;
  }

  $INC{"TComboBoxDemo.pm"} = 1;
}

use_ok 'TComboBoxDemo';

SKIP: {
  skip 'Manual test not enabled', 3 unless ManualTestsEnabled();
  my $app;
  lives_ok { $app = new_ok( 'TComboBoxDemo' ) or die } 'init';
  lives_ok { $app->run() } 'run';
  lives_ok { undef $app } 'done';
}

done_testing;
