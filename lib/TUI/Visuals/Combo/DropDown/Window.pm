package TUI::Visuals::Combo::DropDown::Window;
# ABSTRACT: Internal popup for a Visuals combo box

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use TUI::toolkit;
use TUI::toolkit::Types qw( :types );
use TUI::Drivers::Const qw( :evXXXX :kbXXXX );
use TUI::Drivers::Event;
use TUI::Drivers::Util qw( ctrlToArrow );
use TUI::Visuals::Combo::Window;
use TUI::Visuals::Const qw(
  COMBO_DROPDOWN
  cmComboBoxSelectionChanged
  cmComboBoxTextChanged
);
use TUI::Views::Const qw( cmCancel );
use TUI::Views::Util qw( message );

sub name() { 'VComboDropDownWindow' }

extends TComboWindow;

has combo         => ( is => 'bare' );
has deferredEvent => ( is => 'bare' );
has deferredEdit  => ( is => 'bare' );
has inputState    => ( is => 'bare' );

sub handleEvent {    # void ($event)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $event ) = $sig->( @_ );
  if ( $event->{what} == evKeyDown ) {
    my $keyCode = ctrlToArrow( $event->{keyDown}{keyCode} );
    my $alt = $event->{keyDown}{controlKeyState} & kbAltShift;
    my $box = $self->{combo};
    if ( $keyCode == kbF4
      || ( $alt && ( $keyCode == kbUp || $keyCode == kbDown ) )
    ) {
      $self->endModal( cmCancel );
      $self->clearEvent( $event );
      return;
    }

    my $character = $event->{keyDown}{charScan}{charCode} >= ord ' '
      && ( !$alt || $event->{keyDown}{controlKeyState} & kbCtrlShift );
    if ( $keyCode == kbTab || $keyCode == kbShiftTab
      || $keyCode == kbLeft || $keyCode == kbRight
      || $keyCode == kbBack || $keyCode == kbDel || $character
    ) {
      $self->{deferredEvent} = TEvent->new();
      $self->{deferredEvent}->assign( $event );
      $self->{deferredEdit} =
        $keyCode == kbBack || $keyCode == kbDel || $character;
      $self->endModal( cmCancel );
      $self->clearEvent( $event );
      return;
    }

    my $viewer = $self->{viewer};
    my $item = $viewer->{focused};
    my $navigate = true;
    SWITCH: for ( $keyCode ) {
      kbUp == $_ and do { $item--; last; };
      kbDown == $_ and do { $item++; last; };
      kbPgUp == $_ and do { $item -= $viewer->{size}{y}; last; };
      kbPgDn == $_ and do { $item += $viewer->{size}{y}; last; };
      kbHome == $_ and do { $item = 0; last; };
      kbEnd == $_ and do { $item = $box->listCount() - 1; last; };
      DEFAULT: { $navigate = false; }
    }
    if ( $navigate || $keyCode == kbEnter ) {
      $viewer->focusItemNum( $item ) if $navigate;
      if ( $viewer->{focused} != $box->listIndex() ) {
        my $oldText = $box->text();
        $box->listIndex( $viewer->{focused} );
        my $textChanged = $box->style() == COMBO_DROPDOWN
          && $box->text() ne $oldText;
        if ( $self->{inputState} ) {
          $self->{inputState} = [
            @{ $box->{input} }{ qw( curPos firstPos selStart selEnd anchor ) }
          ];
        }
        message( $box->{owner}, evBroadcast, cmComboBoxSelectionChanged,
          $box );
        message( $box->{owner}, evBroadcast, cmComboBoxTextChanged, $box )
          if $textChanged && $box->{owner};
      }
      $self->endModal( cmCancel ) if $keyCode == kbEnter;
      $self->clearEvent( $event );
      return;
    }
  }
  $self->SUPER::handleEvent( $event );
  return;
}

1;

__END__

=pod

=head1 NAME

TUI::Visuals::Combo::DropDown::Window - Internal combo-box popup

=head1 HIERARCHY

  TObject
    TView
      TGroup
        TWindow
          TComboWindow
            VComboDropDownWindow

=head1 DESCRIPTION

This internal C<TComboWindow> subclass handles keyboard navigation and
editing for the popup of a style C<0> L<VComboBox|TUI::Visuals::ComboBox>.
The list-only popup extends it for style C<2>.

=head1 SEE ALSO

L<TComboWindow|TUI::Visuals::Combo::Window>,
L<VComboBox|TUI::Visuals::ComboBox>

=head1 AUTHORS

=over

=item * Borland International (original Turbo Vision design)

=item * J. Schneider <brickpool@cpan.org> (Perl implementation and maintenance)

=back

=head1 COPYRIGHT AND LICENSE

Copyright (c) 1990-1994, 1997 by Borland International

Copyright (c) 2026 the L</AUTHORS> as listed above.

This software is licensed under the MIT license (see the LICENSE file, which is
part of the distribution).

=cut
