package TUI::Visuals::Combo::Window;
# ABSTRACT: Popup window for combo box entries

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use Exporter 'import';
our @EXPORT = qw(
  TComboWindow
  new_TComboWindow
);

use Carp ();
use Storable ();
use TUI::toolkit;
use TUI::toolkit::Types qw(
  Maybe
  :is
  :types
);

use TUI::Drivers::Const qw( evMouseDown );
use TUI::Objects::Rect;
use TUI::Visuals::Combo::Viewer;
use TUI::Visuals::Const qw( cpComboWindow );
use TUI::Views::Const qw(
  cmCancel
  sbHandleKeyboard
  sbVertical
  wfClose
  wnNoNumber
);
use TUI::Views::Palette;
use TUI::Views::Window;

sub TComboWindow() { __PACKAGE__ }
sub name() { 'TComboWindow' }
sub new_TComboWindow { __PACKAGE__->from( @_ ) }

extends TWindow;

# protected attributes
has viewer => ( is => 'ro' );

sub BUILDARGS {    # \%args (%args)
  state $sig = signature(
    method => 1,
    named  => [
      bounds  => Object,
      items   => Maybe[Object],
      focused => Int
    ],
    caller_level => +1,
  );
  my ( $class, $args ) = $sig->( @_ );
  local $Carp::CarpLevel = $Carp::CarpLevel + 1;
  my $base = $class->SUPER::BUILDARGS(
    bounds => $args->{bounds}, 
    title  => '', 
    number => wnNoNumber,
  );
  return { %$base, %$args };
}

sub BUILD {    # void (\%args)
  my ( $self, $args ) = @_;
  assert ( @_ == 2 );
  assert ( is_Object $self );
  assert ( is_HashRef $args );
  $self->{flags} = wfClose;
  my $bounds = $self->getExtent();
  $bounds->grow( -1, -1 );
  $self->{viewer} = TComboViewer->new(
    bounds     => $bounds,
    vScrollBar => $self->standardScrollBar( sbVertical | sbHandleKeyboard ),
    items      => $args->{items}, 
    focused    => $args->{focused},
  );
  $self->insert( $self->{viewer} );
  return;
}

sub from {    # $obj ($bounds, $items|undef, $focused)
  state $sig = signature(
    method => 1,
    pos => [Object, Maybe[Object], Int]
  );
  my ( $class, @args ) = $sig->( @_ );
  return $class->new( bounds => $args[0], items => $args[1], 
    focused => $args[2] );
}

# Palette layout:
# 1 = frame passive, 2 = frame active, 3 = frame icon,
# 4 = scrollbar page area, 5 = scrollbar controls,
# 6 = combo viewer normal text, 7 = combo viewer selected text.
sub getPalette {    # $palette ()
  state $sig = signature(
    method => Object,
    pos    => [],
  );
  $sig->( @_ );
  state $palette = TPalette->new(
    data => cpComboWindow, 
    size => length cpComboWindow,
  );
  return $palette->clone();
}

sub getSelection {    # $index ()
  state $sig = signature(
    method => Object, 
    pos => [],
  );
  my ( $self ) = $sig->( @_ );
  return $self->{viewer}{focused};
}

sub handleEvent {    # void ($event)
  state $sig = signature(
    method => Object, 
    pos   => [Object],
  );
  my ( $self, $event ) = $sig->( @_ );
  $self->SUPER::handleEvent( $event );
  if ( $event->{what} == evMouseDown
    && !$self->mouseInView( $event->{mouse}{where} )
  ) {
    $self->endModal( cmCancel );
    $self->clearEvent( $event );
  }
  return;
}

sub write :method {    # void ($os)
  state $sig = signature(
    method => Object, 
    pos    => [Object],
  );
  my ( $self, $os ) = $sig->( @_ );
  $self->SUPER::write( $os );
  $os->put( $self->{viewer} );
  return;
}

sub read :method {    # $self ($is)
  state $sig = signature(
    method => Object, 
    pos    => [Object],
  );
  my ( $self, $is ) = $sig->( @_ );
  $self->SUPER::read( $is );
  $self->{viewer} = $is->get();
  return $self;
}

sub build {    # $obj ()
  my ( $class ) = @_;
  assert ( @_ == 1 );
  assert ( is_Str $class );
  assert ( Storable::is_retrieving );
  return $class->new( bounds => TRect->new(), items => undef, focused => 0 );
}

1;

__END__

=pod

=head1 NAME

TUI::Visuals::Combo::Window - Internal combo-box popup window

=head1 HIERARCHY

  TObject -> TView -> TGroup -> TWindow -> TComboWindow

=head1 SYNOPSIS

  use TUI::Objects;
  use TUI::Visuals;

  my $item = TComboItem->new(
    text => 'Alpha', value => 1, next => undef,
  );
  my $window = TComboWindow->new(
    bounds  => TRect->new( ax => 0, ay => 0, bx => 20, by => 4 ),
    items   => $item,
    focused => 0,
  );

=head1 DESCRIPTION

This internal L<TWindow|TUI::Views::Window> subclass presents a linked list of
L<TComboItem|TUI::Visuals::Combo::Item> entries. It contains a
L<TComboViewer|TUI::Visuals::Combo::Viewer> and serves as a drop-down popup.

The viewer handles entry navigation and, for popups, acceptance or
cancellation. A mouse click outside a popup cancels it. The selected
zero-based item index can be retrieved with C<getSelection>.

=head2 Commonly Used Features

The combo-box display creates this window when the user opens its drop-down.
Applications normally interact with the selection through the owning combo
box; direct use of this internal window is not required.

=head1 CONSTRUCTOR

=head2 C<new>

  my $window = TComboWindow->new(
    bounds  => $bounds,
    items   => $items,
    focused => 0,
  );

Creates a popup with the supplied bounds, linked items, and initial focused
index. C<items> may be C<undef>.

=head2 C<new_TComboWindow>

  my $window = new_TComboWindow( $bounds, $items, $focused );

Factory-style constructor using positional bounds, items, and focused index.

=head1 METHODS

=head2 C<getPalette>

  my $palette = $window->getPalette();

Returns a clone of the popup window palette.

=head2 C<getSelection>

  my $index = $window->getSelection();

Returns the zero-based index of the currently focused item in the popup.

=head2 C<handleEvent>

  $window->handleEvent( $event );

Handles window events and cancels a modal popup when a mouse click occurs
outside its bounds. Entry navigation is handled by the contained viewer.

=head1 SEE ALSO

L<TWindow|TUI::Views::Window>,
L<TComboBox|TUI::Visuals::Combo::Box>,
L<TComboItem|TUI::Visuals::Combo::Item>,
L<TComboViewer|TUI::Visuals::Combo::Viewer>

=head1 AUTHORS

=over

=item * Borland International (original Turbo Vision design)

=item * J. Schneider <brickpool@cpan.org> (Perl implementation and maintenance)

=back

=head1 CONTRIBUTORS

=over

=item * Vanni Brutto L<https://github.com/zanac>

=back

=head1 COPYRIGHT AND LICENSE

Copyright (c) 1990-1994, 1997 by Borland International

Copyright (c) 2026 the L</AUTHORS> and L</CONTRIBUTORS> as listed above.

This software is licensed under the MIT license (see the LICENSE file, which is
part of the distribution).

=cut
