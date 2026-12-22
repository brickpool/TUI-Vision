package TUI::Visuals::Combo::Box;
# ABSTRACT: Single-selection dropdown combo box

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use Exporter 'import';
our @EXPORT = qw(
  TComboBox
  new_TComboBox
);

use Storable ();
use TUI::toolkit;
use TUI::toolkit::Types qw( Maybe :is :types );
use TUI::Drivers::Const qw(
  :evXXXX
  kbDown
  kbEnter
);
use TUI::Drivers::Util qw( ctrlToArrow );
use TUI::Objects::Rect;
use TUI::Visuals::Combo::Window;
use TUI::Visuals::Const qw(
  cmComboBoxSelectionChanged
  cpComboBox
);
use TUI::Views::Const qw(
  cmOK
  ofFirstClick
  ofSelectable
  sfFocused
  sfSelected
);
use TUI::Views::DrawBuffer;
use TUI::Views::Palette;
use TUI::Views::Util qw( message );
use TUI::Views::View;

# A single-line, single-selection combo box opens a TComboWindow on a click
# or Space, Enter, or Down. The popup is built like THistoryWindow; a mouse
# selection, Enter, or double-click accepts an entry, and Esc or an outside
# click cancels it.

sub TComboBox() { __PACKAGE__ }
sub name() { 'TComboBox' }
sub new_TComboBox { __PACKAGE__->from( @_ ) }

extends TView;

# public attributes
has focused  => ( is => 'rw', default => 0 );
has text     => ( is => 'rw' );
has value    => ( is => 'rw', default => 0 );

# protected attributes
has items    => ( is => 'ro', default => sub { die 'required' } );
has numItems => ( is => 'ro', default => 0 );

sub BUILDARGS {    # \%args (%args)
  state $sig = signature(
    method => 1,
    named  => [
      bounds  => Object, 
      items   => Maybe[Object],
      focused => Int, { default => 0 },
    ],
    caller_level => +1,
  );
  my ( $class, $args ) = $sig->( @_ );
  return { %$args };
}

sub BUILD {    # void (\%args)
  my ( $self, $args ) = @_;
  assert ( @_ == 2 );
  assert ( is_Object $self );
  assert ( is_HashRef $args );
  $self->{options}   |= ofSelectable | ofFirstClick;
  $self->{eventMask} |= evBroadcast;
  $self->newList( $args->{items}, $args->{focused} );
  return;
}

sub from {    # $obj ($bounds, $items, |$focused)
  state $sig = signature(
    method => 1, 
    pos    => [
      Object, 
      Maybe[Object], 
      Int, { default => 0 }
    ],
  );
  my ( $class, @args ) = $sig->( @_ );
  return $class->new( bounds => $args[0], items => $args[1], 
    focused => $args[2] );
}

sub draw {    # void ()
  state $sig = signature(
    method => Object, 
    pos    => [] 
  );
  my ( $self ) = $sig->( @_ );
  my $buffer = TDrawBuffer->new();
  my $color = $self->mapColor( $self->{state} & sfFocused ? 2 : 1 );
  $buffer->moveChar( 0, ' ', $color, $self->{size}{x} );
  if ( defined $self->{text} && $self->{size}{x} > 3 ) {
    $buffer->moveStr( 1, substr( $self->{text}, 0, $self->{size}{x} - 3 ),
      $color );
  }
  if ( $self->{size}{x} > 1 ) {
    $buffer->moveChar( $self->{size}{x} - 2, chr 31, $self->mapColor( 3 ), 1 );
  }
  $self->writeLine( 0, 0, $self->{size}{x}, 1, $buffer );
  return;
}

# Palette layout: 1 = normal text, 2 = focused text, 3 = arrow.
sub getPalette {    # $palette ()
  state $sig = signature(
    method => Object,
    pos    => [] 
  );
  $sig->( @_ );
  state $palette = TPalette->new(
    data => cpComboBox, 
    size => length cpComboBox,
  );
  return $palette->clone();
}

sub handleEvent {    # void ($event)
  state $sig = signature(
    method => Object, 
    pos    => [Object] 
  );
  my ( $self, $event ) = $sig->( @_ );
  $self->SUPER::handleEvent( $event );
  if ( $self->{numItems} > 0
    && ( $event->{what} == evMouseDown
      || ( $event->{what} == evKeyDown
        && ( $event->{keyDown}{charScan}{charCode} == ord ' '
          || $event->{keyDown}{keyCode} == kbEnter
          || ctrlToArrow( $event->{keyDown}{keyCode} ) == kbDown )
      )
    )
  ) {
    my $bounds = $self->getBounds();
    $bounds->{a}{y}++;
    my $rows = $self->{numItems} < 8 ? $self->{numItems} : 8;
    $bounds->{b}{y} = $bounds->{a}{y} + $rows + 2;
    $bounds->intersect( $self->{owner}->getExtent() );
    my $window = $self->initComboWindow( $bounds );
    if ( $window ) {
      if ( $self->{owner}->execView( $window ) == cmOK ) {
        my $selected = $window->getSelection();
        if ( $selected != $self->{focused} ) {
          $self->focusItem( $selected );
          message( $self->{owner}, evBroadcast, cmComboBoxSelectionChanged, 
            $self );
        }
      }
      $self->destroy( $window );
    }
    $self->drawView();
    $self->clearEvent( $event );
  } #/ if ( $self->{numItems}...)
  return;
}

sub initComboWindow {    # $window ($bounds)
  state $sig = signature(
    method => Object, 
    pos    => [Object] 
  );
  my ( $self, $bounds ) = $sig->( @_ );
  return TComboWindow->new(
    bounds  => $bounds, 
    items   => $self->{items}, 
    focused => $self->{focused},
  );
}

sub focusItem {    # void ($item)
  state $sig = signature(
    method => Object, 
    pos    => [Int] 
  );
  my ( $self, $index ) = $sig->( @_ );
  return unless $self->{numItems};
  $index = 0 if $index < 0;
  $index = $self->{numItems} - 1
    if $index >= $self->{numItems};

  my $item = $self->{items};
  $item = $item->{next} for 1 .. $index;

  $self->{focused} = $index;
  $self->{text}    = $item->{text};
  $self->{value}   = $item->{value};
  $self->drawView();
  return;
}

sub setState {    # void ($state, $enable)
  state $sig = signature(
    method => Object, 
    pos    => [PositiveOrZeroInt, Bool] 
  );
  my ( $self, $state, $enable ) = $sig->( @_ );
  $self->SUPER::setState( $state, $enable );
  # TView::setState does not repaint on focus or selection changes. As in
  # TCluster and TButton, redraw to avoid retaining the previous color.
  $self->drawView()
    if $state & ( sfSelected | sfFocused );
  return;
}

sub newList {    # void ($items, |$focused)
  state $sig = signature(
    method => Object, 
    pos    => [
      Maybe[Object], 
      Int, { optional => 1 }
    ],
  );
  my ( $self, $items, $focused ) = $sig->( @_ );
  $focused = 0 
    unless defined $focused;
  $self->{items} = $items;
  $self->{numItems} = 0;
  for ( my $item = $items; $item; $item = $item->{next} ) {
    $self->{numItems}++;
  }
  $self->{focused} = 0;
  $self->{text} = undef;
  $self->{value} = 0;
  if ( $self->{numItems} ) {
    $self->focusItem( $focused );
  }
  else {
    $self->drawView();
  }
  return;
}

sub write :method {    # void ($os)
  state $sig = signature(
    method => Object, 
    pos    => [Object] 
  );
  my ( $self, $os ) = $sig->( @_ );
  $self->SUPER::write( $os );
  $os->put(
    $self->{items}, 
    $self->{numItems}, 
    $self->{focused},
    $self->{text}, 
    $self->{value}
  );
  return;
}

sub read :method {    # $self ($is)
  state $sig = signature(
    method => Object, 
    pos    => [Object] 
  );
  my ( $self, $is ) = $sig->( @_ );
  $self->SUPER::read( $is );
  $self->{items}    = $is->get();
  $self->{numItems} = $is->get();
  $self->{focused}  = $is->get();
  $self->{text}     = $is->get();
  $self->{value}    = $is->get();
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

TUI::Visuals::Combo::Box - Internal combo-box display component

=head1 HIERARCHY

  TObject -> TView -> TComboBox

=head1 SYNOPSIS

  use TUI::Objects;
  use TUI::Visuals;

  my $item = TComboItem->new(
    text  => 'Alpha', 
    value => 1, 
    next  => undef,
  );
  my $box = TComboBox->new(
    bounds  => TRect->new( ax => 0, ay => 0, bx => 20, by => 1 ),
    items   => $item,
    focused => 0,
  );

=head1 DESCRIPTION

This internal L<TView|TUI::Views::View> subclass provides the single-line
display and drop-down interaction used by L<VComboBox|TUI::Visuals::ComboBox>.
It displays the focused entry from a linked list of
L<TComboItem|TUI::Visuals::Combo::Item> objects. It is an implementation
component, not the primary combo-box interface.

Clicking the view, or pressing Space, Enter, or Down, opens a popup when the
list is nonempty. Accepting a different entry updates the displayed text and
value and broadcasts C<cmComboBoxSelectionChanged> to the owner.

=head2 Commonly Used Features

The combo-box implementation supplies a list when constructing the view.
Use C<focusItem> to select an entry or C<newList> to replace the entries;
opening the drop-down lets the user choose an entry interactively.

=head1 ATTRIBUTES

=over 4

=item C<focused>

Read/write zero-based index of the focused item. It is clamped to the available
list when set through C<focusItem>.

=item C<text>

Read/write displayed text. It is set from the focused item and is C<undef>
when the list is empty.

=item C<value>

Read/write value associated with the focused item. It is reset to C<0> when
the list is empty.

=back

=head1 CONSTRUCTOR

=head2 C<new>

  my $box = TComboBox->new(
    bounds  => $bounds,
    items   => $items,
    focused => 0,
  );

Creates the display with the supplied bounds, linked items, and initial
focused index. C<items> may be C<undef>.

=head2 C<new_TComboBox>

  my $box = new_TComboBox( $bounds, $items, $focused );

Factory-style constructor using positional bounds, items, and focused index.
The focused index defaults to C<0>.

=head1 METHODS

=head2 C<draw>

  $box->draw();

Draws the displayed text and drop-down arrow using the appropriate focused or
normal palette color.

=head2 C<focusItem>

  $box->focusItem( $index );

Focuses the item at the zero-based index, updates C<text> and C<value>, and
redraws the view. The index is clamped to the list bounds; an empty list is
left unchanged.

=head2 C<getPalette>

  my $palette = $box->getPalette();

Returns a clone of the combo-box display palette.

=head2 C<handleEvent>

  $box->handleEvent( $event );

Handles input for the display. Mouse click, Space, Enter, or Down opens the
popup when entries are available. If the popup accepts a different entry, the
box updates its focused item and broadcasts
C<cmComboBoxSelectionChanged>.

=head2 C<initComboWindow>

  my $window = $box->initComboWindow( $bounds );

Creates a combo-box popup using the supplied bounds and this box's current
items and focused index.

=head2 C<newList>

  $box->newList( $items );
  $box->newList( $items, $focused );

Replaces the linked list of items and initializes the focused entry. The
optional focused index defaults to C<0>; an empty list clears the displayed
text and resets the value to C<0>.

=head2 C<setState>

  $box->setState( $state, $enable );

Sets or clears view state flags. Changes involving focus or selection redraw
the view.

=head1 SEE ALSO

L<TView|TUI::Views::View>,
L<VComboBox|TUI::Visuals::ComboBox>,
L<TComboItem|TUI::Visuals::Combo::Item>,
L<TComboViewer|TUI::Visuals::Combo::Viewer>,
L<TComboWindow|TUI::Visuals::Combo::Window>,
L<TUI::Visuals::Const>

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
