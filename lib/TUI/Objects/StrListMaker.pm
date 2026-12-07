package TUI::Objects::StrListMaker;
# ABSTRACT: builds a persistent string-list resource

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use Exporter 'import';
our @EXPORT = qw(
  TStrListMaker
  new_TStrListMaker
);

use Storable qw(
  freeze
  thaw
);
use TUI::toolkit;
use TUI::toolkit::Types qw(
  Object
  PositiveOrZeroInt
  Str
  is_Bool
  is_HashRef
  is_Object
  is_PositiveOrZeroInt
  is_Str
);

use TUI::Objects::Object;
use TUI::Objects::Stream;
use TUI::Objects::Streamable;

sub TStrListMaker() { __PACKAGE__ }
sub name() { 'TStringList' }
sub new_TStrListMaker { __PACKAGE__->from(@_) }

extends TObject;
with: *DOES = TStreamable->can('DOES');

# private attributes
has strSize   => ( is => 'bare', default => sub { die 'required' } );
has strings   => ( is => 'bare', default => sub { {} } );
has indexSize => ( is => 'bare', default => sub { die 'required' } );

sub BUILDARGS {    # \%args ($strSize, $indexSize)
  state $sig = signature(
    method => 1,
    named => [
      strSize   => PositiveOrZeroInt,
      indexSize => PositiveOrZeroInt,
    ],
    caller_level => +1,
  );
  my ( $class, $args ) = $sig->( @_ );
  return { %$args };
}

sub from {    # $obj ($strSize, $indexSize)
  state $sig = signature(
    method => 1,
    pos    => [PositiveOrZeroInt, PositiveOrZeroInt],
  );
  my ( $class, $strSize, $indexSize ) = $sig->( @_ );
  return $class->new( strSize => $strSize, indexSize => $indexSize );
}

sub put {    # void ($key, $string)
  state $sig = signature(
    method => Object,
    pos    => [PositiveOrZeroInt, Str],
  );
  my ( $self, $key, $string ) = $sig->( @_ );
  $self->{strings}{$key} = $string
    unless exists $self->{strings}{$key};
  return;
}

sub write :method {    # void ($os)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $os ) = $sig->( @_ );
  assert ( Storable::is_storing );
  $os->put( $self->{strings} );
  return;
}

sub read :method {    # $self ($is)
  state $sig = signature(
    method => Object,
    pos    => [Object],
  );
  my ( $self, $is ) = $sig->( @_ );
  assert ( Storable::is_retrieving );
  require TUI::Objects::StringList;
  bless $self, 'TUI::Objects::StringList';
  %$self = %{ TUI::Objects::StringList->build() };
  $self->read( $is );
  return $self;
}

sub STORABLE_freeze {    # @list ($cloning)
  my ( $self, $cloning ) = @_;
  assert ( is_Object $self );
  assert ( is_Bool $cloning );
  assert ( not $cloning );

  my $stream = TStream->new();
  $self->write( $stream );
  return freeze $stream;
}

sub STORABLE_thaw {    # void ($cloning, $serialized, @)
  my ( $self, $cloning, $serialized ) = @_;
  assert ( is_Object $self );
  assert ( is_Bool $cloning );
  assert ( is_Str $serialized );
  assert ( not $cloning );

  my $stream = thaw $serialized;
  $self->read( $stream );
  return; 
}

1;

__END__

=pod

=head1 NAME

TUI::Objects::StrListMaker - collect strings for a keyed string list

=head1 HIERARCHY

  TObject
    TStrListMaker

=head1 SYNOPSIS

  use Storable qw( freeze thaw );
  use TUI::Objects;

  my $maker = new_TStrListMaker(128, 16);
  $maker->put(1, 'Hello');
  my $strings = thaw( freeze($maker) );
  my $text = $strings->get(1);

=head1 DESCRIPTION

C<TStrListMaker> collects strings indexed by nonnegative integer keys for use
in a string list. Use L</put> to add strings.

The collected strings can be serialized for later use as a
L<TStringList|TUI::Objects::StringList>. Restoring a serialized
C<TStrListMaker> produces a C<TStringList>, not another C<TStrListMaker>.

=head1 CONSTRUCTOR

=head2 new

  my $maker = TStrListMaker->new(
    strSize   => $strSize,
    indexSize => $indexSize,
  );

Creates a maker with the specified nonnegative size arguments. The current
implementation does not enforce them as capacity limits.

=head2 new_TStrListMaker

  my $maker = new_TStrListMaker($strSize, $indexSize);

Creates a maker using the positional constructor arguments: string-buffer
size followed by index size.

=head1 METHODS

=head2 put

  $maker->put($key, $string);

Associates C<$string> with the nonnegative integer C<$key>. If the key is
already present, the original string remains unchanged.

=head1 SEE ALSO

L<TStringList|TUI::Objects::StringList>,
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
