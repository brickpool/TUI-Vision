package TUI::Visuals::Combo::Viewer;
# ABSTRACT: List viewer for combo box entries

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use Exporter 'import';
our @EXPORT = qw(
  TComboViewer
  new_TComboViewer
);

use Carp ();
use Storable ();
use Terminal::WCWidth qw( wcswidth );
use TUI::toolkit;
use TUI::toolkit::Types qw(
  Maybe
  :is
  :types
);

use TUI::Drivers::Const qw(
  :evXXXX
  kbEnter
  kbEsc
);
use TUI::Objects::Rect;
use TUI::Visuals::Const qw( cpComboViewer );
use TUI::Views::Const qw(
  cmCancel
  cmOK
);
use TUI::Views::ListViewer;
use TUI::Views::Palette;

sub TComboViewer() { __PACKAGE__ }
sub name() { 'TComboViewer' }
sub new_TComboViewer { __PACKAGE__->from( @_ ) }

extends TListViewer;

# protected attributes
has items => ( is => 'ro', default => sub { die 'required' } );

my $itemAt = sub {    # $item|undef ($items|undef, $index)
  my ( $items, $index ) = @_;
  assert ( @_ == 2 );
  assert ( !defined $items or is_Object $items );
  assert ( is_Int $index );
  while ( $items && $index-- > 0 ) {
    $items = $items->{next};
  }
  return $items;
};

sub BUILDARGS {    # \%args (%args)
  state $sig = signature(
    method => 1,
    named  => [
      bounds     => Object,
      vScrollBar => Maybe[Object], { alias => 'aVScrollBar' },
      items      => Maybe[Object], { alias => 'aItems' },
      focused    => Int,           { alias => 'aFocused' },
    ],
    caller_level => +1,
  );
  my ( $class, $args ) = $sig->( @_ );
  local $Carp::CarpLevel = $Carp::CarpLevel + 1;
  my $base = $class->SUPER::BUILDARGS(
    bounds     => $args->{bounds}, 
    numCols    => 1, 
    hScrollBar => undef,
    vScrollBar => $args->{vScrollBar},
  );
  return { %$base, %$args };
}

sub BUILD {    # void (\%args)
  my ( $self, $args ) = @_;
  assert ( @_ == 2 );
  assert ( is_Object $self );
  assert ( is_HashRef $args );
  my $count = 0;
  for ( my $item = $self->{items}; $item; $item = $item->{next} ) {
    $count++;
  }
  $self->setRange( $count );
  if ( $count ) {
    my $focused = $args->{focused};
    $focused = 0 if $focused < 0;
    $focused = $count - 1 if $focused >= $count;
    $self->focusItem( $focused );
  }
  return;
}

sub from {    # $obj ($bounds, $aVScrollBar|undef, $aItems|undef, $aFocused)
  state $sig = signature(
    method => 1,
    pos    => [Object, Maybe[Object], Maybe[Object], Int],
  );
  my ( $class, @args ) = $sig->( @_ );
  return $class->new( bounds => $args[0], vScrollBar => $args[1], 
    items => $args[2], focused => $args[3] );
}

# Palette layout: 1 = active, 2 = inactive, 3 = focused, 4 = selected,
# 5 = divider.
sub getPalette {    # $palette ()
  state $sig = signature(
    method => Object,
    pos    => [],
  );
  $sig->( @_ );
  state $palette = TPalette->new(
    data => cpComboViewer, 
    size => length cpComboViewer,
  );
  return $palette->clone();
}

sub getText {    # void (\$dest, $item, $maxChars)
  state $sig = signature(
    method => Object, 
    pos    => [ScalarRef, Int, Int],
  );
  my ( $self, $dest, $index, $maxChars ) = $sig->( @_ );
  my $item = $itemAt->( $self->{items}, $index );
  $$dest = $item && $index >= 0 
         ? substr( $item->{text}, 0, $maxChars ) 
         : '';
  return;
}

sub handleEvent {    # void ($event)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $event ) = $sig->( @_ );
  if ( $event->{what} == evKeyDown
    && $event->{keyDown}{keyCode} == kbEnter
  ) {
    $self->endModal( cmOK );
    $self->clearEvent( $event );
  }
  elsif (
    ( $event->{what} == evKeyDown && $event->{keyDown}{keyCode} == kbEsc )
    || ( $event->{what} == evCommand
      && $event->{message}{command} == cmCancel )
  ) {
    $self->endModal( cmCancel );
    $self->clearEvent( $event );
  }
  elsif ( $event->{what} == evMouseDown ) {
    # A single click selects an entry and closes the popup, as in a native
    # combo box. Mouse events reaching this viewer land inside it; the
    # scrollbar is a separate sibling view. TComboWindow handles outside
    # clicks and closes the popup with cmCancel.
    $self->SUPER::handleEvent( $event );    # Update the focused row.
    $self->endModal( cmOK );
    $self->clearEvent( $event );
  }
  elsif ( $event->{what} == evKeyDown
    && $event->{keyDown}{charScan}{charCode} != ord ' '
    && $event->{keyDown}{charScan}{charCode} != 0
  ) {
    # Incremental search finds the next entry starting with the typed
    # character, ignoring case and wrapping around.
    my $typed = lc chr $event->{keyDown}{charScan}{charCode};
    for my $offset ( 1 .. $self->{range} ) {
      my $candidate = ( $self->{focused} + $offset ) % $self->{range};
      my $text;
      $self->getText( \$text, $candidate, 255 );
      if ( length $text && lc substr( $text, 0, 1 ) eq $typed ) {
        $self->focusItemNum( $candidate );
        $self->drawView();
        last;
      }
    }
    $self->clearEvent( $event );
  }
  else {
    $self->SUPER::handleEvent( $event );
  }
  return;
}

sub getValue {    # $value ($item)
  state $sig = signature(
    method => Object,
    pos    => [Int],
  );
  my ( $self, $index ) = $sig->( @_ );
  my $item = $itemAt->( $self->{items}, $index );
  return $item && $index >= 0 ? $item->{value} : 0;
}

sub itemWidth {    # $width ()
  state $sig = signature(
    method => Object,
    pos    => [],
  );
  my ( $self ) = $sig->( @_ );
  my $width = 0;
  for my $index ( 0 .. $self->{range} - 1 ) {
    my $text;
    $self->getText( \$text, $index, 255 );
    my $length = wcswidth( $text );
    $width = $length if $length > $width;
  }
  return $width;
}

sub write :method {    # void ($os)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $os ) = $sig->( @_ );
  $self->SUPER::write( $os );
  $os->put( $self->{items} );
  return;
}

sub read :method {    # $self ($is)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $is ) = $sig->( @_ );
  $self->SUPER::read( $is );
  $self->{items} = $is->get();
  return $self;
}

sub build {    # $obj ()
  my ( $class ) = @_;
  assert ( @_ == 1 );
  assert ( is_Str $class );
  assert ( Storable::is_retrieving );
  return $class->new( bounds => TRect->new(), vScrollBar => undef, 
    items => undef, focused => 0 );
}

1;

__END__

=pod

=head1 NAME

TUI::Visuals::Combo::Viewer - Internal list viewer for combo-box entries

=head1 HIERARCHY

  TObject
    TView
      TListViewer
        TComboViewer

=head1 SYNOPSIS

  use TUI::Objects;
  use TUI::Visuals;

  my $viewer = TComboViewer->new(
    bounds => TRect->new( ax => 0, ay => 0, bx => 20, by => 4 ),
    vScrollBar => undef,
    items      => undef,
    focused    => 0,
  );

=head1 DESCRIPTION

This internal L<TListViewer|TUI::Views::ListViewer> subclass displays
L<TComboItem|TUI::Visuals::Combo::Item> entries in the popup window. It is an
implementation component, not the primary combo-box interface.

The viewer takes its entries as a linked list and supplies their text and
values to the list-view behavior inherited from C<TListViewer>. It supports
keyboard and mouse selection, including case-insensitive incremental search
by the first character of an entry.

=head1 CONSTRUCTOR

=head2 new

  my $viewer = TComboViewer->new(
    bounds     => $bounds,
    vScrollBar => $scrollBar,
    items      => $items,
    focused    => 0,
  );

Creates a combo-box list viewer.

=over

=item bounds

Bounding rectangle of the viewer (L<TRect|TUI::Objects::Rect>).

=item vScrollBar

Optional vertical scroll bar (L<TScrollBar|TUI::Views::ScrollBar> or
C<undef>).

=item items

First entry in a linked list of L<TComboItem|TUI::Visuals::Combo::Item>
objects, or C<undef> for an empty list.

=item focused

Initial zero-based entry index. It is clamped to the available range when the
list is nonempty (I<Int>).

=back

=head2 new_TComboViewer

  my $viewer = new_TComboViewer( $bounds, $vScrollBar, $items, $focused );

Factory-style constructor using positional arguments.

=head1 METHODS

=head2 getPalette

  my $palette = $viewer->getPalette();

Returns a clone of the palette used to draw combo-box entries.

=head2 getText

  $viewer->getText(\$dest, $index, $maxChars);

Stores the text of the indexed entry in C<$dest>, truncated to at most
C<$maxChars> characters. Stores an empty string when the index does not
identify an entry.

=head2 getValue

  my $value = $viewer->getValue($index);

Returns the value associated with the indexed entry. Returns C<0> if the index
does not identify an entry.

=head2 handleEvent

  $viewer->handleEvent($event);

Handles viewer input. Enter accepts the focused entry; Escape or a cancel
command cancels selection. A mouse click accepts the focused row. Typing a
non-space character searches forward, ignoring case, for the next entry whose
text starts with that character.

=head2 itemWidth

  my $width = $viewer->itemWidth();

Returns the display-cell width of the widest entry, measured using the
terminal's character-width rules.

=head1 SEE ALSO

L<TListViewer|TUI::Views::ListViewer>,
L<TComboItem|TUI::Visuals::Combo::Item>,
L<TComboBox|TUI::Visuals::Combo::Box>,
L<TComboWindow|TUI::Visuals::Combo::Window>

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
