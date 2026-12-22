package TUI::Visuals::Combo::Simple::Viewer;
# ABSTRACT: Internal viewer for an embedded combo-box list

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use TUI::toolkit;
use TUI::toolkit::Types qw( :types );
use TUI::Visuals::Combo::Viewer;
use TUI::Views::ListViewer ();

sub name() { 'VComboEmbeddedViewer' }

extends TComboViewer;

has selectedIndex => ( is => 'bare', default => -1 );

sub handleEvent {    # void ($event)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $event ) = $sig->( @_ );
  TUI::Views::ListViewer::handleEvent( $self, $event );
  return;
}

sub isSelected {    # $bool ($item)
  state $sig = signature(
    method => Object,
    pos    => [Int],
  );
  my ( $self, $item ) = $sig->( @_ );
  return $item == $self->{selectedIndex};
}

sub write :method {    # void ($os)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $os ) = $sig->( @_ );
  $self->SUPER::write( $os );
  $os->put( $self->{selectedIndex} );
  return;
}

sub read :method {    # $self ($is)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $is ) = $sig->( @_ );
  $self->SUPER::read( $is );
  $self->{selectedIndex} = $is->get();
  return $self;
}

1;

__END__

=pod

=head1 NAME

TUI::Visuals::Combo::Simple::Viewer - Internal embedded combo-box viewer

=head1 HIERARCHY

  TObject
    TView
      TListViewer
        TComboViewer
          VComboEmbeddedViewer

=head1 DESCRIPTION

This internal C<TComboViewer> subclass displays the permanently visible list
of a style C<1> L<VComboBox|TUI::Visuals::ComboBox>. It keeps the selected
entry marked and leaves mouse handling to the list viewer without closing a
popup.

=head1 SEE ALSO

L<TComboViewer|TUI::Visuals::Combo::Viewer>,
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
