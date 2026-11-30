package TUI::Common::I18N;
# ABSTRACT: Base class for TUI::Vision localizations

use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use parent 'Locale::Maketext';

1

__END__

=head1 NAME

TUI::Common::I18N - base class for TUI localization handles

=head1 SYNOPSIS

  use TUI::Common::Locale qw(loc);

  my $label = loc('Colors');

=head1 DESCRIPTION

C<TUI::Common::I18N> is the base class for language-specific localization
handles used by L<TUI::Common::Locale>. It inherits from L<Locale::Maketext>;
language subclasses provide their message lexicons through C<%Lexicon>.

Applications normally use L<TUI::Common::Locale> to select a language and
translate messages. This module supplies the common base for those handles.

=head1 SEE ALSO

L<TUI::Common::Locale>, L<TUI::Common::Text>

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
