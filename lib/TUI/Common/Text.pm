package TUI::Common::Text;
# ABSTRACT: Turbo Vision text globals.

use strict;
use warnings;
use utf8;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use File::Spec ();

use TUI::Common::CodePage qw( %UTF8_TO_CP437 );
use TUI::Common::Locale (
  Class    => 'TUI::Vision',
  Style    => 'gettext',
  Export   => 't',
  Path     => File::Spec->catdir( 'locale', 'TUI', 'Vision' ),
  Encoding => 'cp437',
);

no warnings 'once';

# We use the UnitedStates code page (cp437)
my $toCP437 = sub {
  my ( $text ) = @_;
  return pack 'C*' => map {
    exists $UTF8_TO_CP437{$_}
      ? $UTF8_TO_CP437{$_}
      : die sprintf( "No CP437 mapping for U+%04X\n", ord );
  } split //, $text;
};

# TVTEXT1.CPP
$TUI::Views::View::specialChars = [
  map { $toCP437->( $_ ) } ( '»', '«', '→', '←', ' ', ' ' )
];

$TUI::Dialogs::RadioButtons::button = " ( ) ";

$TUI::Menus::MenuBox::frameChars =
  ( ' ┌─┐  └─┘  │ │  ├─┤ ' )->$toCP437();

$TUI::Views::Frame::initFrame =
  "\x06\x0A\x0C\x05\x00\x05\x03\x0A\x09\x16\x1A\x1C\x15\x00\x15\x13\x1A\x19";
  # Indices into frameChars: "┌─┐│ │└─┘╔═╗║ ║╚═╝"

$TUI::Views::Frame::frameChars = $toCP437->(
  '   └ │┌├ ┘─┴┐┤┬┼' .
  '   ╚ ║╔╟ ╝═╧╗╢╤ '
);

$TUI::Views::Frame::closeIcon  = ( '[~■~]' )->$toCP437();
$TUI::Views::Frame::zoomIcon   = ( '[~↑~]' )->$toCP437();
$TUI::Views::Frame::unZoomIcon = ( '[~↕~]' )->$toCP437();
$TUI::Views::Frame::dragIcon   = ( '~─┘~' )->$toCP437();

$TUI::Editors::Indicator::dragFrame   = ( '═' )->$toCP437();
$TUI::Editors::Indicator::normalFrame = ( '─' )->$toCP437();

$TUI::Dialogs::History::icon = ( '▐~↓~▌' )->$toCP437();
  
$TUI::ColorSel::ColorSelector::icon = ( '█' )->$toCP437();

$TUI::ColorSel::MonoSelector::button    = " ( ) ";
$TUI::ColorSel::MonoSelector::normal    = t("Normal");
$TUI::ColorSel::MonoSelector::highlight = t("Highlight");
$TUI::ColorSel::MonoSelector::underline = t("Underline");
$TUI::ColorSel::MonoSelector::inverse   = t("Inverse");

$TUI::ColorSel::ColorDialog::colors     = t("Colors");
$TUI::ColorSel::ColorDialog::groupText  = t("~G~roup");
$TUI::ColorSel::ColorDialog::itemText   = t("~I~tem");
$TUI::ColorSel::ColorDialog::forText    = t("~F~oreground");
$TUI::ColorSel::ColorDialog::bakText    = t("~B~ackground");
$TUI::ColorSel::ColorDialog::textText   = t("Text ");
$TUI::ColorSel::ColorDialog::colorText  = t("Color");
$TUI::ColorSel::ColorDialog::okText     = t("O~K~");
$TUI::ColorSel::ColorDialog::cancelText = t("Cancel");

$TUI::Dialogs::InputLine::rightArrow = ( '▶' )->$toCP437();
$TUI::Dialogs::InputLine::leftArrow  = ( '◀' )->$toCP437();

$TUI::Menus::StatusLine::hintSeparator = ( '│ ' )->$toCP437();

$TUI::Dialogs::CheckBoxes::button = " [ ] ";

$TUI::Views::ScrollBar::vChars = ( '▲▼▒■▓' )->$toCP437();
$TUI::Views::ScrollBar::hChars = ( '◀▶▒■▓' )->$toCP437();

$TUI::Dialogs::Button::shadows = ( '▄█▀' )->$toCP437();
$TUI::Dialogs::Button::markers = "[]";

$TUI::StdDlg::DirListBox::pathDir   = ( '└─┬' )->$toCP437();
$TUI::StdDlg::DirListBox::firstDir  = ( '└┬─' )->$toCP437();
$TUI::StdDlg::DirListBox::middleDir = ( ' ├─' )->$toCP437();
$TUI::StdDlg::DirListBox::lastDir   = ( ' └─' )->$toCP437();
$TUI::StdDlg::DirListBox::drives    = t("Drives");
$TUI::StdDlg::DirListBox::graphics  = ( '└├─' )->$toCP437();

$TUI::Editors::FileEditor::backupExt = '.BAK';

# TVTEXT2.CPP
$TUI::Validate::PXPictureValidator::errorMsg = 
  t("Error in picture format.\n %s");
$TUI::Validate::FilterValidator::errorMsg = 
  t("Invalid character in input");
$TUI::Validate::RangeValidator::errorMsg = 
  t("Value not in the range %d to %d");
$TUI::Validate::StringLookupValidator::errorMsg =
	t("Input is not in list of valid strings");

$TUI::Validate::RangeValidator::validUnsignedChars = "+0123456789";
$TUI::Validate::RangeValidator::validSignedChars   = "+-0123456789";

$TUI::Views::ListViewer::emptyText = t("<empty>");

$TUI::Help::HelpWindow::helpWinTitle = t('Help');
$TUI::Help::HelpFile::invalidContext = 
  t("\n No help available in this context.");

$TUI::Editors::EditWindow::clipboardTitle = t('Clipboard');
$TUI::Editors::EditWindow::untitled       = t('Untitled');

$TUI::StdDlg::FileList::tooManyFiles = t("Too many files.");

$TUI::App::Program::exitText = t("~Alt-X~ Exit");

$TUI::MsgBox::MsgBoxText::yesText         = t("~Y~es");
$TUI::MsgBox::MsgBoxText::noText          = t("~N~o");
$TUI::MsgBox::MsgBoxText::okText          = t("O~K~");
$TUI::MsgBox::MsgBoxText::cancelText      = t("Cancel");
$TUI::MsgBox::MsgBoxText::warningText     = t("Warning");
$TUI::MsgBox::MsgBoxText::errorText       = t("Error");
$TUI::MsgBox::MsgBoxText::informationText = t("Information");
$TUI::MsgBox::MsgBoxText::confirmText     = t("Confirm");

$TUI::StdDlg::ChDirDialog::changeDirTitle = t("Change Directory");
$TUI::StdDlg::ChDirDialog::dirNameText    = t("Directory ~n~ame");
$TUI::StdDlg::ChDirDialog::dirTreeText    = t("Directory ~t~ree");
$TUI::StdDlg::ChDirDialog::okText         = t("O~K~");
$TUI::StdDlg::ChDirDialog::chdirText      = t("~C~hdir");
$TUI::StdDlg::ChDirDialog::revertText     = t("~R~evert");
$TUI::StdDlg::ChDirDialog::helpText       = t("Help");
$TUI::StdDlg::ChDirDialog::drivesText     = t("Drives");
$TUI::StdDlg::ChDirDialog::invalidText    = t("Invalid directory");

$TUI::StdDlg::FileDialog::filesText        = t("~F~iles");
$TUI::StdDlg::FileDialog::openText         = t("~O~pen");
$TUI::StdDlg::FileDialog::okText           = t("O~K~");
$TUI::StdDlg::FileDialog::replaceText      = t("~R~eplace");
$TUI::StdDlg::FileDialog::clearText        = t("~C~lear");
$TUI::StdDlg::FileDialog::cancelText       = t("Cancel");
$TUI::StdDlg::FileDialog::helpText         = t("~H~elp");
$TUI::StdDlg::FileDialog::invalidDriveText = t("Invalid drive or directory");
$TUI::StdDlg::FileDialog::invalidFileText  = t("Invalid file name.");

$TUI::StdDlg::FileInfoPane::pmText = t("p");
$TUI::StdDlg::FileInfoPane::amText = t("a");
$TUI::StdDlg::FileInfoPane::months = [ '', map { t($_) } qw(
  Jan Feb Mar Apr May Jun
  Jul Aug Sep Oct Nov Dec
)];

$TUI::App::DeskTop::defaultBkgrnd = ( '░' )->$toCP437();

$TUI::Drivers::SystemError::errorString = [ map { t($_) } (
  "Disk in drive %c is write protected",
  "Unknown unit %c",
  "Disk is not ready in drive %c",
  "Critical error (unknown command) on drive %c",
  "Data integrity error on drive %c",
  "Critical error (bad request) on drive %c",
  "Seek error on drive %c",
  "Unknown media type in drive %c",
  "Sector not found on drive %c",
  "Printer out of paper",
  "Write fault on drive %c",
  "Read fault on drive %c",
  "General failure on drive %c",
  "Sharing violation on drive %c",
  "Lock violation on drive %c",
  "Disk change invalid on drive %c",
  "FCB unavailable",
  "Sharing buffer overflow",
  "Code page mismatch",
  "Out of input",
  "Insufficient disk space on drive %c",
  "Insert diskette in drive %c",
)];

$TUI::Drivers::SystemError::sRetryOrCancel = t("~Enter~ Retry  ~Esc~ Cancel");

# TOUTLINE.CPP
$TUI::Outline::OutlineViewer::graphChars = ( ' │├└──+─' )->$toCP437();

# CALC.CPP
$TUI::Gadgets::Calculator::keyChar = [ map { $toCP437->( $_ ) } (
  "C", "←", "%", "±",
  "7", "8", "9", "/",
  "4", "5", "6", "*",
  "1", "2", "3", "-",
  "0", ".", "=", "+",
) ];

1;

__END__

=head1 NAME

TUI::Common::Text - shared Turbo Vision text resources

=head1 SYNOPSIS

  use TUI::Common::Text;

  $TUI::Help::HelpWindow::helpWinTitle = 'Assistance';

=head1 DESCRIPTION

C<TUI::Common::Text> initializes shared text and character resources in
their respective packages. The variables are accessed by their fully
qualified names and are not exported. Some character resources use CP437
byte values.

For the global variables, see L<TUI::Manual::Reference::Globals>.

=head1 SEE ALSO

L<TUI::Common>, L<TUI::Manual::Reference::Globals>

=head1 AUTHORS

=over

=item * Borland International (original Turbo Vision design)

=item * J. Schneider <brickpool@cpan.org> (Perl implementation and maintenance)

=back

=head1 CONTRIBUTORS

=over

=item * Eric Woodruff

=back

=head1 COPYRIGHT AND LICENSE

Copyright (c) 1990-1994, 1997 by Borland International

Copyright (c) 1995, 2026 the L</AUTHORS> and L</CONTRIBUTORS> as listed above.

This software is licensed under the MIT license (see the LICENSE file, which is
part of the distribution).

=cut
