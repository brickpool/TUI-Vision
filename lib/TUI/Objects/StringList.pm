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

use Carp             ();
use File::Spec       ();
use I18N::LangTags   ();
use Locale::Maketext ();
use Locale::PO       ();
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
has handle => ( is => 'bare' );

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
  return ref $self->{handle}
    ? $self->{handle}->maketext("$key")
    : '';
}

sub load {    # $self (@tags)
  state $sig = signature(
    method => Object,
    pos    => [
      ArrayRef[Str], { slurpy => 1 },
    ],
  );
  my ( $self, $tags ) = $sig->( @_ );

  for my $tag ( @$tags ) {
    I18N::LangTags::is_language_tag( $tag )
      or Carp::croak( "Invalid language tag '$tag'" );
  }

  require TUI::Objects::StrListMaker;
  my $resourceClass = $TUI::Objects::StrListMaker::resourceClass;
  my $includePath   = $TUI::Objects::StrListMaker::includePath;

  unless ( $resourceClass->isa('Locale::Maketext') ) {
    no strict 'refs';
    push @{"${resourceClass}::ISA"}, 'Locale::Maketext';
  }

  my $modulePrefix = $resourceClass;
  $modulePrefix =~ s{::}{/}g;
  $modulePrefix .= '/';

  my $hook = sub {
    my ( $hook, $filename ) = @_;

    return
      unless index( $filename, $modulePrefix ) == 0
      && $filename =~ /\.pm\z/;

    my $language = substr( $filename, length $modulePrefix, -length '.pm' );
    return 
      if $language =~ m{/};

    # This decodes Maketext's virtual class suffix only.
    # It does not modify the original language tag or PO filename.
    $language =~ tr/_/-/;

    opendir my $dh, $includePath
      or return;

    my $poFile;
    while ( defined( my $name = readdir $dh ) ) {
      next unless $name =~ /\A(.+)\.po\z/;
      my $candidate = $1;

      next
        unless I18N::LangTags::is_language_tag( $candidate );

      if ( I18N::LangTags::same_language_tag( $candidate, $language ) ) {
        $poFile = File::Spec->catfile( $includePath, $name );
        last;
      }
    }

    closedir $dh;

    return 
      unless defined $poFile;

    my $entries = Locale::PO->load_file_asarray( $poFile, 'UTF-8' ) 
      or Carp::croak( "Could not read string-list resource '$poFile'" );

    my %lexicon;
    for my $entry ( @$entries ) {
      next if $entry->obsolete();
      next if $entry->fuzzy();

      my $key = $entry->dequote( $entry->msgid() );

      next unless length $key;

      $key =~ /\A(?:0|[1-9][0-9]*)\z/ && $key <= 65535
        or Carp::croak( "Invalid string ID '$key' in '$poFile'" );

      my $quoted = $entry->msgstr();
      next unless defined $quoted;

      my $string = $entry->dequote( $quoted );
      next unless length $string;

      # Escape Maketext special characters: ~, [, and ]
      $string =~ s/~(?=[~\[\]])/~~/g;
      $string =~ s/([\[\]])/~$1/g;
  
      $lexicon{$key} = $string;
    }

    my $package = $filename;
    $package =~ s{[/\\]}{::}g;
    $package =~ s{\.pm\z}{};

    {
      no strict 'refs';
      @{"${package}::ISA"} = ( $resourceClass )
        unless $package->isa( $resourceClass );
      %{"${package}::Lexicon"} = %lexicon;
    }

    open my $fh, '<', \"1;\n"
      or Carp::croak( "Could not construct string-list class '$package': $!" );

    return $fh;
  };

  local @INC = ( $hook, @INC );
  local %INC = %INC;

  # Force language classes of this resource class through the hook.
  delete @INC{
    grep { index( $_, $modulePrefix ) == 0 && /\.pm\z/ } keys %INC
  };

  my $handle = $resourceClass->get_handle( @$tags )
    or Carp::croak( "No string resource in $resourceClass" );

  $handle->fail_with( sub { '' } );
  $self->{handle} = $handle;

  return $self;
};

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
  $self->load( $is->get() );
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

String resources are language-specific. A C<TStringList> can be obtained by
restoring a serialized L<TStrListMaker|TUI::Objects::StrListMaker>, or a
language resource can be selected explicitly with L</load>.

=head1 METHODS

=head2 get

  my $string = $strings->get($key);

Returns the string associated with the nonnegative integer C<$key>, or the
empty string if no string is associated with that key.

B<Note:> For straightforward use, this Perl method follows the Pascal
I<Turbo Vision 2.0> form C<Get(Key): String> rather than the C++ output-
parameter form C<get(char *dest, ushort key)>.

=head2 load

  $strings->load(@tags);

Loads and selects the first available language resource for C<@tags> and
returns the C<TStringList> object. If no tags are given, the preferred
language is detected automatically.

Resources are read from PO files beneath 
L<TUI::Objects::StrListMaker/"$includePath">. An exception is raised if no 
suitable language resource is available.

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
