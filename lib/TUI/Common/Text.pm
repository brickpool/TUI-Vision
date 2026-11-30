package TUI::Common::Text;
# ABSTRACT: Turbo Vision text globals.

use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

no warnings 'once';

use TUI::Common::Locale (
  Decode   => 0,
  Encoding => 'cp437',
  Style    => 'gettext',
);

# We use the UnitedStates code page (cp437)

# TVTEXT1.CPP
$TUI::Views::View::specialChars =
  [ "\xAF", "\xAE", "\x1A", "\x1B", ' ', ' ' ];
  # cp437: "»«→←  "

$TUI::Dialogs::RadioButtons::button = " ( ) ";

$TUI::Menus::MenuBox::frameChars =
  " \xDA\xC4\xBF  \xC0\xC4\xD9  \xB3 \xB3  \xC3\xC4\xB4 ";
  # cp437: " ┌─┐  └─┘  │ │  ├─┤ "

$TUI::Views::Frame::initFrame =
  "\x06\x0A\x0C\x05\x00\x05\x03\x0A\x09\x16\x1A\x1C\x15\x00\x15\x13\x1A\x19";
  # Indices into frameChars: "┌─┐│ │└─┘╔═╗║ ║╚═╝"

$TUI::Views::Frame::frameChars =
  "   \xC0 \xB3\xDA\xC3 \xD9\xC4\xC1\xBF\xB4\xC2\xC5".
  "   \xC8 \xBA\xC9\xC7 \xBC\xCD\xCF\xBB\xB6\xD1 ";
  # cp437: "   └ │┌├ ┘─┴┐┤┬┼"
  #        "   ╚ ║╔╟ ╝═╧╗╢╤ "

$TUI::Views::Frame::closeIcon  = "[~\xFE~]";      # cp437: "[~■~]"
$TUI::Views::Frame::zoomIcon   = "[~\x18~]";      # cp437: "[~↑~]"
$TUI::Views::Frame::unZoomIcon = "[~\x12~]";      # cp437: "[~↕~]"
$TUI::Views::Frame::dragIcon   = "~\xC4\xD9~";    # cp437: "~─┘~"

$TUI::Editors::Indicator::dragFrame   = "\xCD";    # cp437: "═"
$TUI::Editors::Indicator::normalFrame = "\xC4";    # cp437: "─"

$TUI::Dialogs::History::icon = "\xDE~\x19~\xDD";    # cp437: "▐~↓~▌"

$TUI::ColorSel::ColorSelector::icon = "\xDB";    # cp437: "█"

$TUI::ColorSel::MonoSelector::button    = " ( ) ";
$TUI::ColorSel::MonoSelector::normal    = loc("Normal");
$TUI::ColorSel::MonoSelector::highlight = loc("Highlight");
$TUI::ColorSel::MonoSelector::underline = loc("Underline");
$TUI::ColorSel::MonoSelector::inverse   = loc("Inverse");

$TUI::ColorSel::ColorDialog::colors     = loc("Colors");
$TUI::ColorSel::ColorDialog::groupText  = loc("~G~roup");
$TUI::ColorSel::ColorDialog::itemText   = loc("~I~tem");
$TUI::ColorSel::ColorDialog::forText    = loc("~F~oreground");
$TUI::ColorSel::ColorDialog::bakText    = loc("~B~ackground");
$TUI::ColorSel::ColorDialog::textText   = loc("Text ");
$TUI::ColorSel::ColorDialog::colorText  = loc("Color");
$TUI::ColorSel::ColorDialog::okText     = loc("O~K~");
$TUI::ColorSel::ColorDialog::cancelText = loc("Cancel");

$TUI::Dialogs::InputLine::rightArrow = "\x10";    # cp437: "►"
$TUI::Dialogs::InputLine::leftArrow  = "\x11";    # cp437: "◄"

$TUI::Menus::StatusLine::hintSeparator = "\xB3 "; # cp437: "│ "

$TUI::Dialogs::CheckBoxes::button = " [ ] ";

$TUI::Views::ScrollBar::vChars = "\x1E\x1F\xB1\xFE\xB2";    # cp437: "▲▼░■▒"
$TUI::Views::ScrollBar::hChars = "\x11\x10\xB1\xFE\xB2";    # cp437: "◄►░■▒"

$TUI::Dialogs::Button::shadows = "\xDC\xDB\xDF";    # cp437: "▄█▀"
$TUI::Dialogs::Button::markers = "[]";

$TUI::StdDlg::DirListBox::pathDir   = "\xC0\xC4\xC2";    # cp437: "└─┬"
$TUI::StdDlg::DirListBox::firstDir  = "\xC0\xC2\xC4";    # cp437: "└┬─"
$TUI::StdDlg::DirListBox::middleDir = " \xC3\xC4";       # cp437: " ├─"
$TUI::StdDlg::DirListBox::lastDir   = " \xC0\xC4";       # cp437: " └─"
$TUI::StdDlg::DirListBox::drives    = loc("Drives");
$TUI::StdDlg::DirListBox::graphics  = "\xC0\xC3\xC4";    # cp437: "└├─"

$TUI::Editors::FileEditor::backupExt = '.BAK';

# TVTEXT2.CPP
$TUI::Validate::PXPictureValidator::errorMsg = 
  loc("Error in picture format.\n %s");
$TUI::Validate::FilterValidator::errorMsg = 
  loc("Invalid character in input");
$TUI::Validate::RangeValidator::errorMsg = 
  loc("Value not in the range %d to %d");
$TUI::Validate::StringLookupValidator::errorMsg =
	loc("Input is not in list of valid strings");

$TUI::Validate::RangeValidator::validUnsignedChars = "+0123456789";
$TUI::Validate::RangeValidator::validSignedChars   = "+-0123456789";

$TUI::Views::ListViewer::emptyText = loc("<empty>");

$TUI::Help::HelpWindow::helpWinTitle = loc('Help');
$TUI::Help::HelpFile::invalidContext = 
  loc("\n No help available in this context.");

$TUI::Editors::EditWindow::clipboardTitle = loc('Clipboard');
$TUI::Editors::EditWindow::untitled       = loc('Untitled');

$TUI::StdDlg::FileList::tooManyFiles = loc("Too many files.");

$TUI::App::Program::exitText = loc("~Alt-X~ Exit");

$TUI::MsgBox::MsgBoxText::yesText         = loc("~Y~es");
$TUI::MsgBox::MsgBoxText::noText          = loc("~N~o");
$TUI::MsgBox::MsgBoxText::okText          = loc("O~K~");
$TUI::MsgBox::MsgBoxText::cancelText      = loc("Cancel");
$TUI::MsgBox::MsgBoxText::warningText     = loc("Warning");
$TUI::MsgBox::MsgBoxText::errorText       = loc("Error");
$TUI::MsgBox::MsgBoxText::informationText = loc("Information");
$TUI::MsgBox::MsgBoxText::confirmText     = loc("Confirm");

$TUI::StdDlg::ChDirDialog::changeDirTitle = loc("Change Directory");
$TUI::StdDlg::ChDirDialog::dirNameText    = loc("Directory ~n~ame");
$TUI::StdDlg::ChDirDialog::dirTreeText    = loc("Directory ~t~ree");
$TUI::StdDlg::ChDirDialog::okText         = loc("O~K~");
$TUI::StdDlg::ChDirDialog::chdirText      = loc("~C~hdir");
$TUI::StdDlg::ChDirDialog::revertText     = loc("~R~evert");
$TUI::StdDlg::ChDirDialog::helpText       = loc("Help");
$TUI::StdDlg::ChDirDialog::drivesText     = loc("Drives");
$TUI::StdDlg::ChDirDialog::invalidText    = loc("Invalid directory");

$TUI::StdDlg::FileDialog::filesText        = loc("~F~iles");
$TUI::StdDlg::FileDialog::openText         = loc("~O~pen");
$TUI::StdDlg::FileDialog::okText           = loc("O~K~");
$TUI::StdDlg::FileDialog::replaceText      = loc("~R~eplace");
$TUI::StdDlg::FileDialog::clearText        = loc("~C~lear");
$TUI::StdDlg::FileDialog::cancelText       = loc("Cancel");
$TUI::StdDlg::FileDialog::helpText         = loc("~H~elp");
$TUI::StdDlg::FileDialog::invalidDriveText = loc("Invalid drive or directory");
$TUI::StdDlg::FileDialog::invalidFileText  = loc("Invalid file name.");

$TUI::StdDlg::FileInfoPane::pmText = loc("p");
$TUI::StdDlg::FileInfoPane::amText = loc("a");
$TUI::StdDlg::FileInfoPane::months = [ '', map { loc($_) } qw(
  Jan Feb Mar Apr May Jun
  Jul Aug Sep Oct Nov Dec
)];

$TUI::App::DeskTop::defaultBkgrnd = "\xB0";    # cp437: "░"

$TUI::Drivers::SystemError::errorString = [ map { loc($_) } (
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

$TUI::Drivers::SystemError::sRetryOrCancel = loc("~Enter~ Retry  ~Esc~ Cancel");

# TOUTLINE.CPP
$TUI::Outline::OutlineViewer::graphChars = 
  "\x20\xB3\xC3\xC0\xC4\xC4+\xC4";
  # cp437: " │├└──+─"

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
