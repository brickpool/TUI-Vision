=pod

=head1 NAME

Compare the VBDOS VComboBox styles with the current implementation.

=head1 DESCRIPTION

Run with C<MANUAL_TESTS=1>, then choose C<Combo box demo> from the File menu.
Live state displays show selection details for Styles 0 and 1, and the index
and text for Style 2.

Event hooks, list mutation, and programmatic assignment are not interactive
in this sample.

=cut

use strict;
use warnings;

use Test::More;
use Test::Exception;

use constant ManualTestsEnabled => exists($ENV{MANUAL_TESTS})
                                && !$ENV{AUTOMATED_TESTING}
                                && !$ENV{NONINTERACTIVE_TESTING};

BEGIN {
  package TComboBoxDemoDialog;

  use TUI::toolkit;
  use TUI::Dialogs;

  extends TDialog;

  has comboBoxes    => ( is => 'rw' );
  has stateDisplays => ( is => 'rw' );

  sub refreshState {
    my ( $self ) = @_;
    return unless $self->{comboBoxes} && $self->{stateDisplays};
    for my $style ( 0 .. 2 ) {
      my $combo = $self->{comboBoxes}[$style];
      my $stateDisplay = $self->{stateDisplays}[$style];
      if ( $style == 2 ) {
        $stateDisplay->setText(
          'Idx:%d | Text:%s',
          $combo->listIndex(),
          $combo->text(),
        );
      }
      else {
        $stateDisplay->setText(
          'Idx:%d | SelStart:%d | SelLen:%d | SelTxt:%s',
          $combo->listIndex(),
          $combo->selStart(),
          $combo->selLength(),
          $combo->selText(),
        );
      }
    }
    return;
  }

  sub handleEvent {
    my ( $self, $event ) = @_;
    $self->SUPER::handleEvent( $event );
    $self->refreshState();
    return;
  }

  $INC{"TComboBoxDemoDialog.pm"} = 1;
}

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
      my $dialog = TComboBoxDemoDialog->new(
        bounds => new_TRect( 12, 2, 68, 21 ),
        title  => 'Combo box styles',
      );
      my $combo;
      my @combos;

      $dialog->insert( new_TStaticText(
        new_TRect( 2, 2, 23, 3 ), '0 - Dropdown Combo:',
      ) );
      $combo = new_VComboBox( new_TRect( 24, 2, 53, 3 ), 0 );
      $combo->sorted( 1 );
      $combo->addItem( 'Red' );
      $combo->addItem( 'amber' );
      $combo->addItem( 'Blue' );
      $combo->listIndex( 0 );
      $dialog->insert( $combo );
      $combos[0] = $combo;

      $dialog->insert( new_TStaticText(
        new_TRect( 2, 5, 23, 6 ), '1 - Simple Combo:',
      ) );
      $combo = new_VComboBox( new_TRect( 24, 5, 53, 11 ), 1 );
      $combo->addItem( 'Perl' );
      $combo->addItem( 'Python' );
      $combo->addItem( 'Ruby' );
      $combo->addItem( 'TUI::Vision' );
      $combo->addItem( 'C' );
      $combo->addItem( 'C++' );
      $combo->addItem( 'Rust' );
      $combo->addItem( 'Go' );
      $combo->listIndex( 0 );
      $dialog->insert( $combo );
      $combos[1] = $combo;

      $dialog->insert( new_TStaticText(
        new_TRect( 2, 13, 23, 14 ), '2 - Dropdown List:',
      ) );
      $combo = new_VComboBox( new_TRect( 24, 13, 53, 14 ), 2 );
      $combo->addItem( 'Small' );
      $combo->addItem( 'Medium' );
      $combo->addItem( 'Large' );
      $combo->listIndex( 1 );
      $dialog->insert( $combo );
      $combos[2] = $combo;

      my @stateDisplays = (
        new_TParamText( new_TRect( 2, 3, 54, 4 ) ),
        new_TParamText( new_TRect( 2, 11, 54, 12 ) ),
        new_TParamText( new_TRect( 2, 14, 54, 15 ) ),
      );
      $dialog->insert( $_ ) for @stateDisplays;
      $dialog->comboBoxes( \@combos );
      $dialog->stateDisplays( \@stateDisplays );
      $dialog->refreshState();

      $dialog->insert( new_TButton(
        new_TRect( 14, 16, 24, 18 ), '~O~K', cmOK, bfDefault,
      ) );
      $dialog->insert( new_TButton(
        new_TRect( 30, 16, 40, 18 ), '~C~ancel', cmCancel, bfNormal,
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
