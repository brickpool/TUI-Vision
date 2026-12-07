package TUI::Objects::StringList;
# ABSTRACT: implements a read-only string list

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use Exporter 'import';
our @EXPORT = qw(
  TStringList
  new_TStringList
);

use Storable qw(
  freeze
  thaw
);
use TUI::toolkit;
use TUI::toolkit::Types qw(
  :is
  :types
);

use TUI::Objects::Object;
use TUI::Objects::Stream;
use TUI::Objects::Streamable;

sub TStringList() { __PACKAGE__ }
sub name() { 'TStringList' }
sub new_TStringList { __PACKAGE__->from(@_) }

extends TObject;
with: *DOES = TStreamable->can('DOES');

# private attributes
has strings => ( is => 'bare', default => sub { {} } );

sub from {    # $obj ()
  state $sig = signature(
    method => 1,
    pos    => [],
  );
  my ( $class ) = $sig->( @_ );
  return $class->new();
}

sub get {    # $string ($key)
  state $sig = signature(
    method => Object,
    pos    => [PositiveOrZeroInt],
  );
  my ( $self, $key ) = $sig->( @_ );
  return exists $self->{strings}{$key}
    ? $self->{strings}{$key}
    : '';
}

sub write :method {    # void ($os)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $os ) = $sig->( @_ );
  assert ( Storable::is_storing );
  assert ( is_Object $self->{handle} );
  ...;
  return;
}

sub read :method {    # $self ($is)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $is ) = $sig->( @_ );
  assert ( Storable::is_retrieving );
  $self->{strings} = $is->get();
  return $self;
}

sub build {    # $obj ()
  my ( $class ) = @_;
  assert ( @_ == 1 );
  assert ( is_Str $class );
  assert ( Storable::is_retrieving );
  return $class->new();
}

1;

__END__

=pod

=head1 NAME

TUI::Objects::StringList - read-only lookup of strings by numeric key

=head1 HIERARCHY

  TObject
    TStringList

=head1 SYNOPSIS

  use Storable qw( freeze thaw );
  use TUI::Objects;

  my $maker = new_TStrListMaker(128, 16);
  $maker->put(1, 'Hello');
  my $strings = thaw( freeze($maker) );
  my $text = $strings->get(1);

=head1 DESCRIPTION

C<TStringList> provides read-only access to strings indexed by nonnegative
integer keys. A lookup for a key that is not present returns the empty string.

A C<TStringList> can be obtained by restoring a serialized
L<TStrListMaker|TUI::Objects::StrListMaker>.

=head1 METHODS

=head2 get

  my $string = $strings->get($key);

Returns the string associated with the nonnegative integer C<$key>, or the
empty string if no string is associated with that key.

B<Note:> For straightforward use, this Perl method follows the Pascal
I<Turbo Vision 2.0> form C<Get(Key): String> rather than the C++ output-
parameter form C<get(char *dest, ushort key)>.

=head1 SEE ALSO

L<TStrListMaker|TUI::Objects::StrListMaker>,
L<TObject|TUI::Objects::Object>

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
