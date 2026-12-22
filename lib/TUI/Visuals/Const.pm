package TUI::Visuals::Const;
# ABSTRACT: Constants for visual components

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use Exporter 'import';

our @EXPORT_OK = qw(
  maxLineLength
);

our %EXPORT_TAGS = (

  cmXXXX => [qw(
    cmComboBoxSelectionChanged
    cmComboBoxTextChanged

    cmFileFocused
    cmDirSelected
    cmNewList
    cmNewSpec
    cmSelected
  )],

  cpXXXX => [qw(
    cpComboBox
    cpComboViewer
    cpComboWindow
  )],

  COMBO_ => [qw(
    COMBO_DROPDOWN
    COMBO_SIMPLE
    COMBO_DROPDOWNLIST
  )],

);

use TUI::StdDlg::Const qw( cmFileFocused );

# add all the other %EXPORT_TAGS ":class" tags to the ":all" class and
# @EXPORT_OK, deleting duplicates
{
  my %seen;
  push
    @EXPORT_OK,
      grep {!$seen{$_}++} @{$EXPORT_TAGS{$_}}
        foreach keys %EXPORT_TAGS;
  push
    @{$EXPORT_TAGS{all}},
      @EXPORT_OK;
}

# Maximum line length inside ComboBox input lines
use constant {
  maxLineLength => 256,
};

use constant {
  COMBO_DROPDOWN     => 0,
  COMBO_SIMPLE       => 1,
  COMBO_DROPDOWNLIST => 2,
};

# Commands
use constant {
  cmComboBoxSelectionChanged => 59,
  cmComboBoxTextChanged      => 1011,
};

use constant {
	cmDirSelected => 1002,
	cmNewList     => 1003,
	cmNewSpec     => 1004,
	cmSelected    => 1005,
};

# Combo box palette layouts

use constant {
  cpComboBox    => "\x13\x14\x16",
  cpComboViewer => "\x06\x06\x07\x06\x06",
  cpComboWindow => "\x13\x13\x15\x18\x17\x13\x14",
};

1

__END__

=pod

=head1 NAME

TUI::Visuals::Const - Constants for visual components

=head1 SYNOPSIS

  use TUI::Visuals::Const qw( :cmXXXX :cpXXXX :COMBO_ );

=head1 DESCRIPTION

Exports visual-component constants individually and by prefix tags. The
C<:cmXXXX> tag includes the C<cmComboBoxSelectionChanged> and
C<cmComboBoxTextChanged> (C<1011>) broadcast commands.
The C<:cpXXXX> tag includes the combo-box, combo-viewer, and combo-window
palette data constants. C<COMBO_DROPDOWN> (C<0>), C<COMBO_SIMPLE> (C<1>),
and C<COMBO_DROPDOWNLIST> (C<2>) select the corresponding
L<VComboBox|TUI::Visuals::ComboBox> style. They can be imported individually
or through C<:COMBO_> or C<:all>.

=head1 SEE ALSO

L<VComboBox|TUI::Visuals::ComboBox>,
L<TUI::Manual::Reference::Constants>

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
