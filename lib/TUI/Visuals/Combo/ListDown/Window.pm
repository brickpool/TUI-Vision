package TUI::Visuals::Combo::ListDown::Window;
# ABSTRACT: Internal popup for a list-only combo box

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use TUI::toolkit;
use TUI::toolkit::Types qw( :types );
use TUI::Drivers::Const qw( :evXXXX :kbXXXX );
use TUI::Drivers::Util qw( ctrlToArrow );
use TUI::Visuals::Const qw( cmComboBoxSelectionChanged );
use TUI::Visuals::Combo::DropDown::Window ();
use TUI::Views::Util qw( message );

sub name() { 'VComboListDropdownWindow' }

extends 'TUI::Visuals::Combo::DropDown::Window';

sub handleEvent {    # void ($event)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $event ) = $sig->( @_ );
  if ( $event->{what} == evKeyDown ) {
    my $keyCode = ctrlToArrow( $event->{keyDown}{keyCode} );
    if ( $keyCode == kbBack || $keyCode == kbDel ) {
      $self->clearEvent( $event );
      return;
    }

    my $alt = $event->{keyDown}{controlKeyState} & kbAltShift;
    my $character = $event->{keyDown}{charScan}{charCode} >= ord ' '
      && ( !$alt || $event->{keyDown}{controlKeyState} & kbCtrlShift );
    if ( $keyCode == kbLeft || $keyCode == kbRight || $character ) {
      my $combo = $self->{combo};
      my $viewer = $self->{viewer};
      my $index;
      if ( $keyCode == kbLeft || $keyCode == kbRight ) {
        my $item = $viewer->{focused} + ( $keyCode == kbLeft ? -1 : 1 );
        $viewer->focusItemNum( $item );
        $index = $viewer->{focused};
      }
      else {
        my $char = chr $event->{keyDown}{charScan}{charCode};
        if ( $char eq ' ' ) {
          $index = $combo->_findNext( $viewer->{focused}, $char );
          $viewer->focusItemNum( $index ) if defined $index;
        }
        elsif ( $char =~ /\A[A-Za-z0-9]\z/ ) {
          $viewer->handleEvent( $event );
          my $text;
          $viewer->getText( \$text, $viewer->{focused}, 255 );
          $index = $viewer->{focused}
            if length $text && lc substr( $text, 0, 1 ) eq lc $char;
        }
      }
      if ( defined $index && $index != $combo->listIndex() ) {
        $combo->listIndex( $index );
        message( $combo->{owner}, evBroadcast, cmComboBoxSelectionChanged,
          $combo );
      }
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

TUI::Visuals::Combo::ListDown::Window - Internal list-only combo-box popup

=head1 HIERARCHY

  TObject
    TView
      TGroup
        TWindow
          TComboWindow
            VComboDropDownWindow
              VComboListDropdownWindow

=head1 DESCRIPTION

This internal popup handles the list-only keyboard behavior of a style C<2>
L<VComboBox|TUI::Visuals::ComboBox>. It uses the combo viewer's incremental
search and adds searching for entries beginning with a space.

=head1 SEE ALSO

L<VComboDropDownWindow|TUI::Visuals::Combo::DropDown::Window>,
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
