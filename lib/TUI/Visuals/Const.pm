package TUI::Visuals::Const;
# ABSTRACT: Constants for visual components

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use Exporter 'import';
use TUI::StdDlg::Const qw( cmFileFocused );

our @EXPORT_OK = qw(
  cmFileFocused
  cmDirSelected
  cmNewList
  cmNewSpec
  cmSelected
);

our %EXPORT_TAGS = (
  cmXXXX => \@EXPORT_OK,
  all    => \@EXPORT_OK,
);

use constant {
  cmDirSelected => 1002,
  cmNewList     => 1003,
  cmNewSpec     => 1004,
  cmSelected    => 1005,
};

1;
