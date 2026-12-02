package TUI::Common::Locale;
# ABSTRACT: Provides localization support for TUI applications

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use Carp ();
use Encode ();
use FindBin;

use parent 'Locale::Maketext::Simple';

sub import {
  my ( $class, %args ) = @_;
  $args{Class}    ||= 'TUI::Common';
  $args{Path}     //= '';
  $args{Decode}   //= 1;
  $args{Encoding} //= 'UTF-8';
  @_ = ( $class, %args );
  goto &Locale::Maketext::Simple::import;
}

my %Loc;

sub load_loc {
  my ( $class, %args ) = @_;

  my $pkg = join '::', grep { defined && length } 
    $args{Class}, $args{Subclass};
  my $style    = lc( $args{Style} || '' );
  my $decode   = $args{Decode}    ? 1 : 0;
  my $encoding = $args{Encoding}  || '';
  my $path     = $args{Path}      || '';
  my $key      = join "\0", $pkg, $style, $decode, $encoding, $path;

  return @{ $Loc{$key} } if exists $Loc{$key};

  if ($path && !-d $path) {
    Carp::croak("Localization path '$path' is not a directory");
  }

  {
    local @INC = $path ? ( $path, @INC ) : @INC;
    eval "require $pkg; 1" or Carp::croak( $@ );
  }

  my $get_handle = sub {
    local @INC = $path ? ( $path, @INC ) : @INC;
    return $pkg->get_handle( @_ );
  };

  my $convert = sub {
    my ( $text ) = @_;
    return $text 
      if $decode && $encoding =~ /^utf-?8$/i;
    return $decode
      ? Encode::decode( $encoding => $text ) 
      : Encode::encode( $encoding => $text );
  };

  my $lh = $get_handle->() or return;

  my $loc;
  if ( $style eq 'maketext' ) {
    $loc = sub {
      return $convert->( $lh->maketext( @_ ) );
    };
  }
  elsif ( $style eq 'gettext' ) {
    $loc = sub {
      my ( $str, @args ) = @_;
      my $text = $lh->maketext( $str, @args );
      $text = Locale::Maketext::Simple::_default_gettext( $text, @args );
      return $convert->( $text );
    };
  }
  else {
    Carp::croak( "Unknown Style: $style" );
  }

  my $loc_lang = sub {
    my $new_lh = $get_handle->( @_ ) or return;
    $lh = $new_lh;
    return 1;
  };

  $Loc{$key} = [ $loc, $loc_lang ];
  return ( $loc, $loc_lang );
} #/ sub load_loc

1

__END__

=pod

=head1 NAME

TUI::Common::Locale - localization functions for TUI applications

=head1 SYNOPSIS

  use TUI::Common::Locale;

  loc_lang('de');
  my $label = loc('Colors');

  # Override the defaults when required:
  use TUI::Common::Locale (
    Class => 'MyApp',    # search MyApp::I18N
  );

  # Encode localized text for TUI::Vision:
  use TUI::Common::Locale (
    Decode   => 0,
    Encoding => 'cp437',
    Style    => 'gettext',
  );

  # Keep localized text unchanged (default):
  use TUI::Common::Locale (
    Decode   => 1,
    Encoding => 'UTF-8',
  );

=head1 DESCRIPTION

C<TUI::Common::Locale> provides localization support for L<TUI::Vision> 
applications. Its public interface follows L<Locale::Maketext::Simple>, 
providing L</loc> for localized text and L</loc_lang> for selecting the active 
language.

Unlike L<Locale::Maketext::Simple>, localization data is provided by
L<Locale::Maketext> language classes rather than L<Locale::Maketext::Lexicon> 
catalogs. By default, language classes are loaded below L<TUI::Common::I18N>.

The defaults are chosen for the TUI environment. Unless overridden during
import, L</Class> is C<TUI::Common>, L</Path> is empty, L</Decode> is true, 
and L</Encoding> is C<UTF-8>.

Applications may override these defaults using the same import options as
L<Locale::Maketext::Simple>.

=head2 Import Options

C<TUI::Common::Locale> accepts the import options provided by
L<Locale::Maketext::Simple>, with the following TUI-specific defaults:

=over

=item Class

Specifies the base class for localization modules. Defaults to C<TUI::Common>.

=item Path

C<Path> refers to a Perl module search path, not to a PO or MO catalog
directory as with L<Locale::Maketext::Simple>. The default is empty.

=item Subclass

Specifies the subclass under the base class where localization modules are 
located. The default is C<I18N>.

=item Export

By default, this module uses C<'loc'> to export the functions L</loc> and 
L</loc_lang> into its caller's namespace. Set an empty string to disable 
exporting.

=item Style

Specifies the localization style. The default is C<maketext>, matching
L<Locale::Maketext::Simple>. Alternatively, C<gettext> uses C<%1> and
C<%quant(%1)> for interpolation.

=item Decode

Unlike L<Locale::Maketext::Simple>, this option controls the direction in which 
L</Encoding> is applied to localized text.

If true, localized text is decoded from L</Encoding> into a Perl character
string. When L</Encoding> is C<UTF-8>, the text is returned unchanged because
localization modules are expected to use UTF-8 source text.

If false, localized text is encoded to L</Encoding> before being returned by
L</loc>.

The default is true.

=item Encoding

Specifies the character encoding used by L</Decode>. The default is C<UTF-8>.

With the default C<Decode> and C<Encoding> settings, localized text is returned
unchanged. With C<Decode> false, C<Encoding> specifies the output encoding used
by L</loc>.

=back

=head1 FUNCTIONS

=head2 loc

  $text = loc($message, @arguments);

Looks up and formats C<$message> using the active language handle. Additional
arguments are passed to the selected formatter. With the default C<maketext>
style, arguments use the C<[_1]> syntax; with C<gettext>, they use C<%1>.
The C<Decode> and C<Encoding> import options control conversion of the
formatted text: with C<Decode> set to 1 and C<Encoding> set to C<UTF-8> (the
defaults), the text is returned unchanged; with C<Decode> set to 1 and another
encoding, it is decoded from that encoding; with C<Decode> set to 0, it is
encoded to C<Encoding>. For the TUI's previous behavior, use
C<Decode =E<gt> 0>, C<Encoding =E<gt> 'cp437'>, and C<Style =E<gt> 'gettext'>.

C<loc> is exported by default.

=head2 loc_lang

  $bool = loc_lang($language);

Selects a handle for the requested language for subsequent calls to C<loc>.
Returns true when the handle is found and false when no handle is available.

C<loc_lang> is exported by default.

=head1 SEE ALSO

L<TUI::Common::I18N>, 
L<Locale::Maketext::Simple>

=head1 AUTHORS

=over

=item * J. Schneider <brickpool@cpan.org>

=back

=head1 CONTRIBUTORS

=over

=item * Audrey Tang <cpan@audreyt.org>

=back

=head1 COPYRIGHT AND LICENSE

Copyright (c) 1990-1994, 1997 by Borland International

Copyright (c) 2003, 2004, 2005, 2006, 2026 the L</AUTHORS> and L</CONTRIBUTORS>
as listed above.

This software is licensed under the MIT license (see the LICENSE file, which is
part of the distribution).

=cut
