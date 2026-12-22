=pod

=head1 NAME

Compare focus and selection in TComboBox and TInputLine.

=head1 DESCRIPTION

Run with C<MANUAL_TESTS=1> and choose C<TComboBox demo> from the File menu.
The dialog contains the PR C<TComboBox> and an independent C<TInputLine>.

=cut

use strict;
use warnings;

use Test::More;
use Test::Exception;

use constant ManualTestsEnabled => exists($ENV{MANUAL_TESTS})
                                && !$ENV{AUTOMATED_TESTING}
                                && !$ENV{NONINTERACTIVE_TESTING};

BEGIN {
  package TComboReferenceDialog;

  BEGIN {
    ::use_ok 'TUI::Dialogs';
    ::use_ok 'TUI::Views';
    ::use_ok 'TUI::toolkit';
  }

  extends TDialog;

  has comboBox     => ( is => 'rw' );
  has inputLine    => ( is => 'rw' );
  has comboStatus  => ( is => 'rw' );
  has inputStatus  => ( is => 'rw' );

  sub refreshState {
    my ( $self ) = @_;
    return unless $self->{comboBox} && $self->{inputLine}
      && $self->{comboStatus} && $self->{inputStatus};

    my $combo = $self->{comboBox};
    my $input = $self->{inputLine};
    $self->{comboStatus}->setText(
      'Focus:%d | Index:%d | Value:%d',
      $combo->getState( sfFocused ) ? 1 : 0,
      $combo->focused(),
      $combo->value(),
    );
    $self->{inputStatus}->setText(
      'Focus:%d | SelStart:%d | SelLen:%d',
      $input->getState( sfFocused ) ? 1 : 0,
      $input->{selStart},
      $input->{selEnd} - $input->{selStart},
    );
    return;
  }

  sub handleEvent {
    my ( $self, $event ) = @_;
    $self->SUPER::handleEvent( $event );
    $self->refreshState();
    return;
  }

  $INC{"TComboReferenceDialog.pm"} = 1;
}

BEGIN {
  package TComboReferenceApp;

  BEGIN {
    ::use_ok 'TUI::App';
    ::use_ok 'TUI::Objects';
    ::use_ok 'TUI::Drivers';
    ::use_ok 'TUI::Views';
    ::use_ok 'TUI::Menus';
    ::use_ok 'TUI::Dialogs';
    ::use_ok 'TUI::Visuals::Combo::Item';
    ::use_ok 'TUI::Visuals::Combo::Box';
    ::use_ok 'TUI::toolkit';
  }

  extends TApplication;

  use constant {
    cmComboReference => 1001,
  };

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
        + new_TMenuItem( '~T~ComboBox demo', cmComboReference,
          kbNoKey, hcNoContext )
        + newLine
        + new_TMenuItem( 'E~x~it', cmQuit, kbAltX, hcNoContext, 'Alt-X' )
    );
  }

  sub handleEvent {
    my ( $self, $event ) = @_;
    $self->SUPER::handleEvent( $event );
    return unless $event->{what} == evCommand;

    if ( $event->{message}{command} == cmComboReference ) {
      my $dialog = TComboReferenceDialog->new(
        bounds => new_TRect( 12, 4, 68, 20 ),
        title  => 'TComboBox comparison',
      );
      my $items = new_TComboItem( 'Amber', 1,
                  new_TComboItem( 'Blue', 2,
                  new_TComboItem( 'Red', 3,
                  undef,
                )));
      my $combo = new_TComboBox( new_TRect( 23, 2, 52, 3 ), $items );
      my $input = new_TInputLine( new_TRect( 23, 6, 52, 7 ), 255 );
      $input->setData( [ 'Amber' ] );

      $dialog->insert( new_TStaticText(
        new_TRect( 2, 2, 21, 3 ), 'PR TComboBox:',
      ) );
      $dialog->insert( $combo );
      $dialog->insert( new_TStaticText(
        new_TRect( 2, 6, 21, 7 ), 'TInputLine:',
      ) );
      $dialog->insert( $input );

      my $comboStatus = new_TParamText( new_TRect( 2, 3, 54, 4 ) );
      my $inputStatus = new_TParamText( new_TRect( 2, 7, 54, 8 ) );
      $dialog->insert( $comboStatus );
      $dialog->insert( $inputStatus );
      $dialog->comboBox( $combo );
      $dialog->inputLine( $input );
      $dialog->comboStatus( $comboStatus );
      $dialog->inputStatus( $inputStatus );
      $dialog->refreshState();

      $dialog->insert( new_TButton(
        new_TRect( 14, 11, 24, 13 ), '~O~K', cmOK, bfDefault,
      ) );
      $dialog->insert( new_TButton(
        new_TRect( 30, 11, 40, 13 ), '~C~ancel', cmCancel, bfNormal,
      ) );

      $deskTop->execView( $dialog );
      $dialog = undef;
    }

    $self->clearEvent( $event );
    return;
  }

  $INC{"TComboReferenceApp.pm"} = 1;
}

use_ok 'TComboReferenceApp';

SKIP: {
  skip 'Manual test not enabled', 3 unless ManualTestsEnabled();
  my $app;
  lives_ok { $app = new_ok( 'TComboReferenceApp' ) or die } 'init';
  lives_ok { $app->run() } 'run';
  lives_ok { undef $app } 'done';
}

done_testing;
