package TUI::Visuals::Combo::Simple::Window;
# ABSTRACT: Internal window for an embedded combo-box list

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use TUI::toolkit;
use TUI::toolkit::Types qw( :is :types );
use TUI::Drivers::Const qw( evKeyDown kbShiftTab kbTab );
use TUI::Visuals::Combo::Simple::Viewer ();
use TUI::Visuals::Combo::Window;
use TUI::Views::Const qw(
  ofFirstClick
  ofTopSelect
  sfActive
  sfSelected
  sfShadow
);
use TUI::Views::Group ();
use TUI::Views::Window ();

sub name() { 'VComboEmbeddedWindow' }

extends TComboWindow;

sub BUILD {    # void (\%args)
  my ( $self, $args ) = @_;
  assert ( @_ == 2 );
  assert ( is_Object $self );
  assert ( is_HashRef $args );

  $self->{flags} = 0;
  $self->{options} |= ofFirstClick;
  $self->{options} &= ~ofTopSelect;
  $self->{state} &= ~sfShadow;

  my $bounds = $self->{viewer}->getBounds();
  my $scrollBar = $self->{viewer}->vScrollBar();
  $self->destroy( $self->{viewer} );
  $self->{viewer} = TUI::Visuals::Combo::Simple::Viewer->new(
    bounds     => $bounds,
    vScrollBar => $scrollBar,
    items      => $args->{items},
    focused    => $args->{focused},
  );
  $self->insert( $self->{viewer} );
  return;
}

sub handleEvent {    # void ($event)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $event ) = $sig->( @_ );
  if ( $event->{what} == evKeyDown
    && ( $event->{keyDown}{keyCode} == kbTab
      || $event->{keyDown}{keyCode} == kbShiftTab )
  ) {
    TUI::Views::Group::handleEvent( $self, $event );
  }
  else {
    TUI::Views::Window::handleEvent( $self, $event );
  }
  return;
}

sub setState {    # void ($aState, $enable)
  state $sig = signature(
    method => Object,
    pos    => [PositiveOrZeroInt, Bool],
  );
  my ( $self, $aState, $enable ) = $sig->( @_ );
  if ( $aState & sfSelected ) {
    TUI::Views::Group::setState( $self, $aState, $enable );
    $self->setState( sfActive, $enable );
  }
  else {
    $self->SUPER::setState( $aState, $enable );
  }
  return;
}

1;

__END__

=pod

=head1 NAME

TUI::Visuals::Combo::Simple::Window - Internal embedded combo-box window

=head1 HIERARCHY

  TObject
    TView
      TGroup
        TWindow
          TComboWindow
            VComboEmbeddedWindow

=head1 DESCRIPTION

This internal C<TComboWindow> subclass contains the permanently visible list
of a style C<1> L<VComboBox|TUI::Visuals::ComboBox>. It leaves dialog focus
traversal to the enclosing dialog and does not close as a popup.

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
