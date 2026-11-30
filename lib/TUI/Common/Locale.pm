package TUI::Common::Locale;
# ABSTRACT: Provides localization support for TUI applications

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use Carp;
use Encode;

use PerlX::Assert::PP;
use TUI::Common::I18N;

use Exporter 'import';

our @EXPORT      = qw( loc );
our @EXPORT_OK   = qw( loc_lang );
our %EXPORT_TAGS = (
	all => [ @EXPORT, @EXPORT_OK ],
);

my $handle;

BEGIN {
  $handle = TUI::Common::I18N->get_handle()
    or Carp::croak( "Cannot create default language handle" );
}

sub loc_lang {
  my ( $language ) = @_;
  assert ( @_ == 1 );
  assert ( defined $language && !ref $language );
  assert ( length $language );

  $handle = TUI::Common::I18N->get_handle( $language )
    or Carp::croak( "Unsupported language '$language'" );
  return;
}

sub loc {
  assert ( @_ >= 1 );
  assert ( $_[0] && !ref $_[0] );
  my $text = $handle->maketext( @_ ) // '';
  return length $text ? Encode::encode( cp437 => $text ) : '';
}

1

__END__

=head1 NAME

TUI::Common::Locale - localization functions for TUI applications

=head1 SYNOPSIS

  use TUI::Common::Locale qw(loc loc_lang);

  loc_lang('de');
  my $label = loc('Colors');

=head1 DESCRIPTION

C<TUI::Common::Locale> provides the C<loc> function for translating message
strings and the C<loc_lang> function for selecting the language used by
subsequent calls. The initial language handle is created when the module is
loaded.

C<loc> passes its arguments to the active L<TUI::Common::I18N> language handle
for lookup and message interpolation. It returns the resulting text encoded
as CP437 bytes; an empty result is returned as an empty string.

=head1 FUNCTIONS

=head2 loc

  $text = loc($message, @arguments);

Looks up and formats C<$message> using the active language handle. Additional
arguments are passed to the message formatter. The returned string is encoded
as CP437 bytes.

C<loc> is exported by default.

=head2 loc_lang

  loc_lang($language);

Selects the language handle for subsequent calls to C<loc>. It raises an
exception if a handle cannot be created for the requested language.

C<loc_lang> must be imported explicitly or through the C<:all> tag.

=head1 SEE ALSO

L<TUI::Common::I18N>, L<TUI::Common::Text>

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
