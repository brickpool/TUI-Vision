package TUI::Common;
# ABSTRACT: Common utilities and constants for the TUI::Vision framework

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use FindBin;
use Import::Into;

use TUI::Common::Const;
require TUI::Common::Locale;
use TUI::Common::Text;

sub import {
  my $target = caller;
  TUI::Common::Const->import::into( $target, qw( :all ) );
  TUI::Common::Locale->import::into( $target, (
    Path     => "$FindBin::Bin/auto",
    Style    => 'gettext',
    Encoding => 'cp437',
  ));
}

sub unimport {
  my $caller = caller;
  TUI::Common::Const->unimport::out_of( $caller );
}

1

__END__

=pod

=head1 NAME

TUI::Common - common constants and text resources

=head1 SYNOPSIS

  use TUI::Common;

  my $find_limit = maxFindStrLen;

=head1 DESCRIPTION

C<TUI::Common> provides common constants, localization functions, and shared
text resources for the L<TUI::Vision> framework.

This module loads common functionality from several components, including:

=over 4

=item * L<TUI::Common::Const> -
System-wide constants, imported into the calling package.

=item * L<TUI::Common::Locale> -
The C<loc> and C<loc_lang> localization functions, imported into the calling
package.

=item * L<TUI::Common::Text> -
Shared text and character resources, initialized in their respective packages
but not imported.

=back

=head1 AUTHORS

=over

=item * Borland International (original Turbo Vision design)

=item * J. Schneider <brickpool@cpan.org> (Perl implementation and maintenance)

=back

=head1 CONTRIBUTORS

Contributors are documented in the POD of the respective framework modules.

=head1 COPYRIGHT AND LICENSE

Copyright (c) 1990-1994, 1997 by Borland International

Copyright (c) 2026 the L</AUTHORS> as listed above.

This software is licensed under the MIT license (see the LICENSE file, which is
part of the distribution).

=cut
