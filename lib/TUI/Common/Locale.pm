package TUI::Common::Locale;
# ABSTRACT: Provides localization support for TUI applications

# -------------------------------------------------------------------------
# Boilerplate
# -------------------------------------------------------------------------

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

# -------------------------------------------------------------------------
# Import modules
# -------------------------------------------------------------------------

use Carp           ();
use Encode         ();
use File::Glob     ();
use File::Spec     ();

# Inherit from Locale::Maketext::Simple to leverage its localization framework.
use parent 'Locale::Maketext::Simple';

# -------------------------------------------------------------------------
# Local variables
# -------------------------------------------------------------------------

my %Loc;

# -------------------------------------------------------------------------
# Public methods
# -------------------------------------------------------------------------

# Clear both the local and inherited localization caches.
sub reload_loc {
  %Loc = ();
}

# Override the inherited loader to select L-M-L or L-PO transparently.
# Cache the resulting localization function independently of the backend.
sub load_loc {
  my ( $class, %args ) = @_;

  my $pkg = join '::', grep { defined && length }
    $args{Class}, $args{Subclass};

  my $path = $args{Path} || $class->auto_path( $args{Class} );
  my $key = join "\0", map { $_ // '' }
    $pkg, $path, $args{Style}, $args{Decode}, $args{Encoding};

  return @{ $Loc{$key} } if exists $Loc{$key};

  my ( $loc, $loc_lang );
  if ( eval { require Locale::Maketext::Lexicon; 1 } ) {
    ( $loc, $loc_lang ) = $class->_load_lml( %args );
  }
  elsif ( eval { require Locale::PO; 1 } ) {
    ( $loc, $loc_lang ) = $class->_load_lpo( %args );
  }
  else {
    return;
  }
  $Loc{$key} = [ $loc, $loc_lang ] if defined $loc;
  return ( $loc, $loc_lang );
}

# -------------------------------------------------------------------------
# Private methods
# -------------------------------------------------------------------------

# Delegate catalog loading to L-M-S without using its internal cache.
sub _load_lml {
  my ( $class, %args ) = @_;
  $class->SUPER::reload_loc();
  return $class->SUPER::load_loc( %args );
}

# Load PO catalogs without Locale::Maketext::Lexicon.
sub _load_lpo {
  my ( $class, %args ) = @_;

  eval { require Locale::Maketext; 1 } or return;

  my $pkg = join '::', grep { defined && length }
    $args{Class}, $args{Subclass};

  # Locate PO catalogs and validate the resource set.
  my $path = $args{Path} || $class->auto_path( $args{Class} )
    or return;

  return unless -d $path;
  my $pattern = File::Spec->catfile( $path, '*.po' );
  $pattern =~ s{\\}{/}g;

  my @catalogs = _find_lexicons( $pattern, $pkg );
  for my $file ( @catalogs ) {
    my ( undef, undef, $name ) = File::Spec->splitpath( $file );
    $name ne 'i-default.po'
      or Carp::croak( "Unsupported localization resource '$file'" );
  }

  # Validate the message style and initialize the Maketext base class.
  my $style = lc( $args{Style} || 'maketext' );
  $style eq 'maketext' || $style eq 'gettext'
    or Carp::croak( "Unknown Style: $style" );

  unless ( $pkg->isa('Locale::Maketext') ) {
    no strict 'refs';
    @{"${pkg}::ISA"} = ( 'Locale::Maketext' );
  }

  # Prepare virtual language classes and initialize the default lexicon.
  my $modulePrefix = $pkg;
  $modulePrefix =~ s{::}{/}g;
  $modulePrefix .= '/';

  my $hook = _make_hook( $pkg, $modulePrefix, \@catalogs, %args );

  # Preload the default lexicon before resolving language handles.
  # This makes fallback translations available through the project class.
  $hook->( $hook, $modulePrefix . 'i_default.pm' );
  {
    no warnings 'once';
    no strict 'refs';
    @{"${pkg}::i_default::ISA"} = ( $pkg )
      unless "${pkg}::i_default"->isa( $pkg );
    ${"${pkg}::Lexicon"}{_AUTO} = 1;
  }

  # Resolve language handles through the hook, preserving load errors.
  my $get_handle = sub {
    my $hook_error;

    # Preserve exceptions raised by the PO loader during require().
    # Maketext may otherwise treat a failed module load as unavailable.
    my $tracking_hook = sub {
      my $fh = eval { $hook->( @_ ) };
      if ( $@ ) {
        $hook_error = $@;
        die $hook_error;
      }
      return $fh;
    };
    local @INC = ( $tracking_hook, @INC );
    local %INC = %INC;

    # Force language classes of this resource class through the hook.
    delete @INC{
      grep { index( $_, $modulePrefix ) == 0 && /\.pm\z/ } keys %INC
    };

    my $handle = $pkg->get_handle( @_ );
    die $hook_error if defined $hook_error;
    return $handle;
  };

  # Create the message formatter and language selection closures.
  my $lh = eval { $get_handle->() } or return;

  my $loc = sub {
    my ( $str, @values ) = @_;
    $str = _gettext( $str )
      if $style eq 'gettext';
    return $lh->maketext( $str, @values );
  };

  my $loc_lang = sub {
    my $new_lh = $get_handle->( @_ ) or return;
    return $lh = $new_lh;
  };

  return ( $loc, $loc_lang );
}

# -------------------------------------------------------------------------
# Private subs
# -------------------------------------------------------------------------

# Convert Gettext placeholders into Locale::Maketext bracket notation.
sub _gettext {
  my ( $str ) = @_;

  $str =~ s{([\~\[\]])}{~$1}g;
  $str =~ s{
    ([%\\]%)
      |
    % (?:
      ([A-Za-z#*]\w*) \(([^)]*)\)
        |
      ([1-9]\d*|\*)
    )
  }{
      $1 ? $1
    : $2 ? "[$2," .Locale::Maketext::Simple::_unescape( $3 ). "]" 
    :      "[_$4]"
  }egx;

  return $str;
}

# Resolve lexicon sources using Locale::Maketext::Lexicon lookup rules.
# Prefer direct paths and wildcards; otherwise search the package tree via @INC.
# Return paths in source order; loading and merging belong to the backend.
sub _find_lexicons {
  my ( $src, $package, $lang ) = @_;

  return File::Glob::bsd_glob( $src ) if $src =~ /\*/;
  return ( $src ) if -e $src;

  my @parts = split /::/, $package;

  if ( defined $lang && length $lang ) {
    $lang = lc $lang;
    $lang =~ tr/-/_/;
  }

  while ( @parts ) {
    my @dirs = ( @parts, defined $lang ? ( $lang ) : () );

    for my $inc ( @INC ) {
      next if ref $inc;

      my $file = File::Spec->catfile( $inc, @dirs, $src );
      return ( $file ) if -e $file;
    }

    for my $inc ( @INC ) {
      next if ref $inc;

      my $file = File::Spec->catfile( $inc, @parts, $src );
      return ( $file ) if -e $file;
    }

    pop @parts;
  }

  return;
}

# Resolve Encoding => 'locale' to the platform's character encoding.
sub _locale_encoding {
  my $codeset;

  eval {
    if ( $^O eq 'MSWin32' ) {
      require Win32::Console;
      my $cp = Win32::Console::OutputCP();

      if ( $cp ) {
        $codeset = $cp == 65001 ? 'UTF-8' : "cp$cp";
      }
    }
    else {
      require POSIX;
      POSIX::setlocale( POSIX::LC_CTYPE(), '' );

      require I18N::Langinfo;
      $codeset = I18N::Langinfo::langinfo(
        I18N::Langinfo::CODESET()
      );
    }
  };

  if ( $codeset ) {
    my $encoding = Encode::find_encoding( $codeset );
    return $encoding->name if $encoding;
  }

  warn "Cannot determine locale encoding; using UTF-8\n";
  return 'UTF-8';
}

# Extract the declared character encoding from a PO catalog header.
sub _source_charset {
  my ( $entries ) = @_;

  my ( $header ) = grep {
    defined $_
      && !$_->obsolete
      && defined $_->msgid
      && $_->dequote( $_->msgid ) eq ''
  } @$entries;

  return unless $header && defined $header->msgstr;

  my $msgstr = $header->dequote( $header->msgstr );

  return $1
    if $msgstr =~ /\bcharset\s*=\s*([^\s;]+)/i;

  return;
}

# Provide virtual Maketext language modules through an @INC hook.
# This lets get_handle() load PO-backed language classes without .pm files.
# The closure retains the catalog and resource-class context.
sub _make_hook {
  my ( $pkg, $modulePrefix, $catalogs, %args ) = @_;

  return sub {
    my ( $hook, $filename ) = @_;

    return
      unless index( $filename, $modulePrefix ) == 0
      && $filename =~ /\.pm\z/;

    # Match the requested language class to its PO catalog.
    # The default language uses i_default.po rather than a regular tag.
    my $language = substr( $filename, length $modulePrefix, -length '.pm' );
    return if $language =~ m{/};
    $language =~ tr/_/-/;

    my @poFiles;
    for my $candidate ( @$catalogs ) {
      my ( undef, undef, $name ) =
        File::Spec->splitpath( $candidate );

      next unless $name =~ /\A(.+)\.po\z/;

      my $tag = $1;
      $tag = lc $tag;
      $tag =~ tr/-/_/;

      my $normalized = lc $language;
      $normalized =~ tr/-/_/;

      next unless $tag eq $normalized;
      push @poFiles, $candidate;
    }
    return unless @poFiles;

    my %lexicon;
    for my $poFile ( @poFiles ) {

      # Read the catalog and convert entries according to L-M-S encoding rules.
      my $entries        = Locale::PO->load_file_asarray( $poFile ) || [];
      my $source_charset = _source_charset( $entries );

      # Follow L-M-S/L-M-L semantics: Encoding implies Decode.
      # Resolve source and target encodings independently before conversion.
      my $decode   = $args{Decode} || 0;
      my $encoding = $args{Encoding};

      # Implies a true value for Decode
      $decode = 1 if $encoding;

      my $target_codeset = $encoding;
      $target_codeset = _locale_encoding()
        if defined $target_codeset && lc( $target_codeset ) eq 'locale';

      my $source_enc;
      if ( defined $source_charset ) {
        $source_enc = Encode::find_encoding( $source_charset )
          or Carp::croak( "Unknown encoding '$source_charset'" );
      }

      my $target_enc;
      if ( defined $target_codeset ) {
        $target_enc = Encode::find_encoding( $target_codeset )
          or Carp::croak( "Unknown encoding '$target_codeset'" );
      }

      # Compare canonical encoding names to avoid unnecessary transcoding.
      my $source_norm = $source_enc ? lc( $source_enc->name ) : '';
      my $target_norm = $target_enc ? lc( $target_enc->name ) : '';

      my $same_encoding = 
          $source_enc  && $target_enc 
        && $source_norm eq $target_norm;

      # Preserve raw bytes unless conversion is requested.
      # Decode to Perl characters, then optionally encode to the target.
      my $convert = sub {
        my ( $raw ) = @_;

        return ''   unless defined $raw;
        return $raw unless $decode && $source_enc;
        return $raw if $same_encoding;

        my $decoded = $source_enc->decode( $raw, Encode::FB_CROAK );

        return $target_enc
          ? $target_enc->encode( $decoded, Encode::FB_CROAK )
          : $decoded;
      };

      # Build the lexicon from active, translated PO entries.
      # Convert both keys and values from Gettext to Maketext notation.
      for my $entry ( @$entries ) {
        next if $entry->obsolete();
        next if $entry->fuzzy();

        my $quoted = $entry->msgid();
        next unless defined $quoted;

        my $msgid = $convert->( $entry->dequote( $quoted ) );
        next unless length $msgid;

        $quoted = $entry->msgstr();
        next unless defined $quoted;

        my $msgstr = $convert->( $entry->dequote( $quoted ) );
        next unless length $msgstr;

        $msgid  = _gettext( $msgid );
        $msgstr = _gettext( $msgstr );

        $lexicon{$msgid} = $msgstr;
      }
    }

    # Populate the virtual language class with the loaded lexicon.
    # Expose the default lexicon through the project class for fallback.
    my $package = $filename;
    $package =~ s{[/\\]}{::}g;
    $package =~ s{\.pm\z}{};

    {
      no strict 'refs';

      @{"${package}::ISA"} = ( $pkg )
        unless $package->isa( $pkg );

      %{"${package}::Lexicon"} = %lexicon;

      if ( $language eq 'i-default' ) {
        *{"${pkg}::Lexicon"} = \%{"${package}::Lexicon"};
      }
    }

    # Return a minimal module body to satisfy require() without a .pm file.
    # The language package and its lexicon have already been created.
    open my $fh, '<', \"1;\n"
      or Carp::croak( "Could not construct localization class '$package': $!" );

    return $fh;
  };
}

1

__END__

=pod

=head1 NAME

TUI::Common::Locale - localization functions for TUI applications

=head1 SYNOPSIS

  use TUI::Common::Locale;

  loc_lang('de');

  my $label = loc('Colors');

Use a separate resource class and catalog directory:

  use TUI::Common::Locale (
    Class => 'MyApp',
    Path  => 'locale/MyApp',
  );

Use Gettext-style placeholders:

  use TUI::Common::Locale (
    Class => 'MyApp',
    Path  => 'locale/MyApp',
    Style => 'gettext',
  );

  my $message = loc('Deleted %1 files', $count);

Request a specific output encoding:

  use TUI::Common::Locale (
    Class    => 'MyApp',
    Path     => 'locale/MyApp',
    Style    => 'gettext',
    Encoding => 'cp437',
  );

=head1 DESCRIPTION

C<TUI::Common::Locale> provides localization support for L<TUI::Vision> 
applications. Its public interface follows L<Locale::Maketext::Simple> and 
provides C<loc> for formatting localized text and C<loc_lang> for selecting the 
active language.

When L<Locale::Maketext::Lexicon> is available, catalog loading is delegated to 
L<Locale::Maketext::Simple>. Otherwise, L<Locale::PO> is used as an alternative 
PO catalog backend. If neither catalog backend is available, the default 
localization behavior of L<Locale::Maketext::Simple> remains available.

The L<Locale::PO> backend is intended to preserve the observable
C<Locale::Maketext::Simple> behavior for PO catalogs, including C<Decode>, 
C<Encoding>, application message style, language selection, and fallback 
behavior.

Applications can therefore use PO catalogs without defining Perl packages for 
every supported language.

By default, catalogs are searched below the C<auto> directory derived from 
C<Class>. Applications can specify another resource class or catalog directory 
through the C<Class> and C<Path> import options.

=head2 PO Catalogs

PO files are named after their language tag:

  de.po
  en.po
  en-US.po

The requested language is selected by L<Locale::Maketext>. Language fallback 
and preference lists passed to C<loc_lang> retain the normal 
L<Locale::Maketext> behavior.

Multiple catalogs resolving to the same language class are combined. If the 
same message identifier occurs more than once, the entry from the later 
processed catalog takes precedence.

PO catalogs may declare their character encoding in the C<charset> parameter of 
the C<Content-Type> header. The catalog backend uses this information according 
to the C<Decode> and C<Encoding> import options.

The syntax used in C<msgid> and C<msgstr> must match the selected C<Style>. 
With the C<maketext> style, catalogs use expressions such as C<[_1]> and 
C<[quant,_1,file,files]>. With the C<gettext> style, they use expressions such 
as C<%1> and C<%quant(%1,file,files)>.

=head2 Import Options

C<TUI::Common::Locale> accepts the import options provided by 
L<Locale::Maketext::Simple>. It changes the default for C<Decode> to true and 
extends catalog loading with an alternative L<Locale::PO> backend.

The following options are relevant to TUI applications.

=over

=item Class

Specifies the base class used for localization. The default is the calling 
package.

C<Class> determines the localization namespace and, unless C<Path> is
specified, the default catalog location.

=item Path

Specifies the directory containing the localization catalogs.

If omitted, the catalog directory is derived from C<Class> using the standard 
L<Locale::Maketext::Simple> C<auto> directory convention.

Automatic path discovery requires C<Class> to refer to a loaded module. For a 
package defined only by an executable script, specify C<Path> explicitly, for 
example:

  use FindBin;
  ...
  Path => "$FindBin::Bin/auto"

=item Subclass

Specifies the name of the localization subclass below C<Class>. The default is 
C<I18N>.

For example, the default localization class for C<MyApp> is C<MyApp::I18N>.

=item Export

Specifies the name used to export C<loc>. The corresponding language selection 
function is exported with C<_lang> appended to that name.

The default export name is C<loc>, which exports C<loc> and C<loc_lang>. Set 
C<Export> to an empty string to disable exporting.

=item Style

Specifies the placeholder syntax used by application messages and catalog 
entries.

The default C<maketext> style uses expressions such as C<[_1]> and
C<[quant,_1,file,files]>.

The C<gettext> style uses expressions such as C<%1> and
C<%quant(%1,file,files)>. These expressions are converted to
L<Locale::Maketext> syntax before lookup and formatting.

The selected style must be used consistently by the application and its PO 
catalogs.

=item Decode

Controls whether catalog entries are decoded into Perl character strings. The 
default is true.

Without C<Encoding>, a false value preserves the original catalog bytes, while 
a true value returns Perl character strings.

Specifying C<Encoding> implies a true value for C<Decode>. In this case, 
catalog entries are converted to the requested encoding, regardless of the 
explicit C<Decode> value.

The resulting representation is therefore:

  Decode  Encoding   Result
  ------  ---------  -------------------------------
  false   omitted    original catalog bytes
  true    omitted    Perl character strings
  either  specified  bytes in the requested encoding

=item Encoding

Specifies the encoding in which catalog entries are stored. Specifying
C<Encoding> implies a true value for C<Decode>.

If set to C<locale>, the encoding is derived from the current runtime
environment. On Windows, the console output code page is used. On other
platforms, the encoding is derived from the current C<LC_CTYPE> locale.

Catalog entries are converted from the character encoding declared by the PO 
catalog to the requested encoding. If no C<Encoding> is specified, C<Decode> 
controls whether catalog entries remain as bytes or are decoded into Perl 
character strings.

=back

=head1 FUNCTIONS

=head2 loc

  $text = loc($message, @arguments);

Looks up C<$message> using the active language and formats it with
C<@arguments>.

With the default C<maketext> style, placeholders use expressions such as 
C<[_1]>. With the C<gettext> style, placeholders use expressions such as C<%1>.

The representation of the returned text is controlled by C<Decode> and
C<Encoding>. Without an explicit C<Encoding>, C<Decode> determines whether 
catalog bytes are decoded into Perl character strings. When C<Encoding> is 
specified, the result uses the requested encoding.

C<loc> is exported by default. The export name can be changed through the 
C<Export> import option.

=head2 loc_lang

  $bool = loc_lang(@languages);

Selects the language handle used by subsequent calls to C<loc>.

C<@languages> is passed to L<Locale::Maketext> as a preference list. The first 
available matching language is selected according to its normal language 
fallback rules.

The function returns a true value when a language handle is found and a false 
value otherwise.

C<loc_lang> is exported by default. If C<Export> changes the name of C<loc>, 
the language selection function is exported with C<_lang> appended to that 
name.

=head1 SEE ALSO

L<Locale::Maketext>,
L<Locale::Maketext::Simple>,
L<Locale::PO>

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
