package TUI::Visuals::Combo::Item;
# ABSTRACT: Entry in a combo box list

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use Exporter 'import';
our @EXPORT = qw(
  TComboItem
  new_TComboItem 
);

use TUI::toolkit;
use TUI::toolkit::Types qw(
  Maybe
  :types
);

sub TComboItem() { __PACKAGE__ }
sub new_TComboItem { __PACKAGE__->from( @_ ) }

# A singly linked combo-box entry has display text and an opaque value, such as
# an enum or an index into another array. The value can be 0 when unused.
# In C++, TComboBox owns the chain and TComboWindow borrows it, as
# THistoryWindow borrows separately managed history strings. Perl keeps
# references instead of explicitly deleting the chain.

# public attributes
has text  => ( is => 'rw', default => '' );
has value => ( is => 'rw', default => 0 );
has next  => ( is => 'rw' );

sub BUILDARGS {    # \%args (%args)
  state $sig = signature(
    method => 1,
    named  => [
      text  => Str,
      value => PositiveOrZeroInt,
      next  => Maybe[Object],
    ],
    caller_level => +1,
  );
  my ( $class, $args ) = $sig->( @_ );
  return { %$args };
}

sub from {    # $obj ($text, $value, $next|undef)
  state $sig = signature(
    method => 1,
    pos    => [Str, PositiveOrZeroInt, Maybe[Object]],
  );
  my ( $class, @args ) = $sig->( @_ );
  return $class->new( text => $args[0], value => $args[1], next => $args[2] );
}

1;

__END__

=pod

=head1 NAME

TUI::Visuals::Combo::Item - Internal linked-list entry for combo boxes

=head1 SYNOPSIS

  use TUI::Objects;
  use TUI::Visuals;

  my $items = TComboItem->new( text => 'Alpha', value => 1, 
      next => TComboItem->new( text => 'Beta',  value => 2, 
      next => TComboItem->new( text => 'Gamma', value => 3, 
      next => undef,
      )));

=head1 DESCRIPTION

This implementation support type represents one entry in a combo-box linked
list. Each entry holds display text, a nonnegative integer value, and a
reference to the next entry or C<undef> at the end of the list. The value can
be used to associate an entry with an application-specific value or index.
Combo-box views traverse this chain to display and select entries.

=head1 ATTRIBUTES

=over 4

=item C<text>

Read/write display text. Defaults to the empty string.

=item C<value>

Read/write nonnegative integer associated with the entry. Defaults to C<0>.

=item C<next>

Read/write reference to the next L<TComboItem|TUI::Visuals::Combo::Item> in
the list, or C<undef> if this is the last entry.

=back

=head1 CONSTRUCTOR

=head2 C<new>

  my $item = TComboItem->new(
    text  => $text,
    value => $value,
    next  => $next,
  );

Creates an entry from named text, value, and next-entry arguments. All three
arguments are required; use C<undef> for C<next> when creating the last entry.

=head2 C<new_TComboItem>

  my $item = new_TComboItem( $text, $value, $next );

Factory-style constructor using positional text, value, and next-entry
arguments. Pass C<undef> for the last entry's C<$next>.

=head1 SEE ALSO

L<TComboBox|TUI::Visuals::Combo::Box>,
L<TComboViewer|TUI::Visuals::Combo::Viewer>,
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
