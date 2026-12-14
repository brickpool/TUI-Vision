package TUI::Objects::ResourceStream;
# ABSTRACT: stream for FRM resource nodes

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use Exporter 'import';
our @EXPORT = qw(
  TResourceStream
  new_TResourceStream
);

use Carp qw( croak );
use Hash::Util::FieldHash qw( fieldhash );
use parent 'TUI::Objects::Stream';

sub TResourceStream() { __PACKAGE__ }
sub new_TResourceStream { __PACKAGE__->from(@_) }
sub from { shift->new(@_) }

fieldhash my %source;

sub new {    # $obj ($node)
  my ( $class, $node ) = @_;
  croak 'TResourceStream requires one FRM AST node as a hash reference'
    unless @_ == 2 && ref $node eq 'HASH';

  my $self = $class->SUPER::new;
  $source{$self} = $node;
  return $self;
}

sub read {    # $node ()
  my ( $self ) = @_;
  croak 'TResourceStream::read takes no arguments' unless @_ == 1;
  return $source{$self};
}

1;

__END__

=pod

=head1 NAME

TUI::Objects::ResourceStream - stream for FRM resource nodes

=head1 HIERARCHY

TStream -> TResourceStream

=head1 SYNOPSIS

  use TUI::Objects;
  use TUI::FormBuilder::Parser;

  my $ast = TUI::FormBuilder::Parser->new->from_string($source);
  my $stream = new_TResourceStream( $ast->{form} );
  my $node = $stream->read;
  $stream->put( $node->{properties}{Caption} );
  my $caption = $stream->get;

=head1 DESCRIPTION

C<TResourceStream> provides an FRM AST node as input for a resource import.
Transformed values are held separately from that source node in last-in,
first-out order: values written as C<A, B, C, D> are read as C<D, C, B, A>,
regardless of how they were split across L</put> calls.

=head2 Commonly Used Features

A C<load> method reads its properties with L</read>, provides the transformed
values with L</put>, lets the inherited class level load through
C<SUPER::load>, and finally consumes its own values with L</get>. Because the
innermost level provides its values last, it receives them first. Each level
reads its own values in reverse order of writing and must consume all of them
before returning.

  my $p = $is->read()->{properties};
  $is->put( $p->{Caption}, $p->{Default} );
  $self->SUPER::load( $is );
  my $default = $is->get();
  my $caption = $is->get();

=head1 CONSTRUCTOR

=head2 new

  my $stream = TResourceStream->new( $node );

Creates a stream for an FRM AST node supplied as a hash reference.

=head2 new_TResourceStream

  my $stream = new_TResourceStream( $node );

Creates a stream for the given FRM AST node.

=head1 METHODS

=head2 get

  my $value = $stream->get;

Removes and returns the most recently provided value. Returns C<undef> if no
value is left.

=head2 put

  $stream->put( @values );

Appends the values unchanged and returns the stream. Unlike
L<TStream|TUI::Objects::Stream>, objects are not serialized; L</get> returns
the same references.

=head2 read

  my $node = $stream->read;

Returns the original AST node reference without consuming it or changing the
provided values. Its C<properties> and C<children> remain accessible through
the node.

=head1 SEE ALSO

L<TStream|TUI::Objects::Stream>, L<TUI::FormBuilder::Parser>

=head1 AUTHORS

=over

=item * Borland International (original Turbo Vision design)

=item * J. Schneider <brickpool@cpan.org> (Perl implementation and maintenance)

=back

=head1 COPYRIGHT AND LICENSE

Copyright (c) 1990-1994, 1997 by Borland International

Copyright (c) 2021-2026 the L</AUTHORS> as listed above.

This software is licensed under the MIT license (see the LICENSE file, which is
part of the distribution).

=cut
