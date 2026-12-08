package TUI::Common::CodePage::cp437;

use strict;
use warnings;

use parent 'TUI::Common::CodePage::cp20127';

# Original Turbo Vision CP437 resources, including IBM control glyphs.
# Scalar references bypass Maketext interpolation.
our %Lexicon = (
  # View
  'TUI::Views::View::specialChars' =>
    [ "\xAF", "\xAE", "\x1A", "\x1B", ' ', ' ' ],

  # MenuBox
  'TUI::Menus::MenuBox::frameChars' =>
    \(" \xDA\xC4\xBF  \xC0\xC4\xD9  \xB3 \xB3  \xC3\xC4\xB4 "),

  # Frame
  'TUI::Views::Frame::frameChars' =>
    \("   \xC0 \xB3\xDA\xC3 \xD9\xC4\xC1\xBF\xB4\xC2\xC5"
    . "   \xC8 \xBA\xC9\xC7 \xBC\xCD\xCF\xBB\xB6\xD1 "),
  'TUI::Views::Frame::closeIcon'  => \("[~\xFE~]"),
  'TUI::Views::Frame::zoomIcon'   => \("[~\x18~]"),
  'TUI::Views::Frame::unZoomIcon' => \("[~\x12~]"),
  'TUI::Views::Frame::dragIcon'   => \("~\xC4\xD9~"),

  # Indicator
  'TUI::Editors::Indicator::dragFrame'   => \("\xCD"),
  'TUI::Editors::Indicator::normalFrame' => \("\xC4"),

  # History
  'TUI::Dialogs::History::icon' => \("\xDE~\x19~\xDD"),

  # ColorSelector
  'TUI::ColorSel::ColorSelector::icon' => \("\xDB"),

  # InputLine
  'TUI::Dialogs::InputLine::rightArrow' => \("\x10"),
  'TUI::Dialogs::InputLine::leftArrow'  => \("\x11"),

  # StatusLine
  'TUI::Menus::StatusLine::hintSeparator' => \("\xB3 "),

  # ScrollBar
  'TUI::Views::ScrollBar::vChars' => \("\x1E\x1F\xB1\xFE\xB2"),
  'TUI::Views::ScrollBar::hChars' => \("\x11\x10\xB1\xFE\xB2"),

  # Button
  'TUI::Dialogs::Button::shadows' => \("\xDC\xDB\xDF"),

  # DirListBox
  'TUI::StdDlg::DirListBox::pathDir'   => \("\xC0\xC4\xC2"),
  'TUI::StdDlg::DirListBox::firstDir'  => \("\xC0\xC2\xC4"),
  'TUI::StdDlg::DirListBox::middleDir' => \(" \xC3\xC4"),
  'TUI::StdDlg::DirListBox::lastDir'   => \(" \xC0\xC4"),
  'TUI::StdDlg::DirListBox::graphics'  => \("\xC0\xC3\xC4"),

  # DeskTop
  'TUI::App::DeskTop::defaultBkgrnd' => \("\xB0"),

  # Outline
  'TUI::Outline::OutlineViewer::graphChars' =>
    \("\x20\xB3\xC3\xC0\xC4\xC4+\xC4"),
  
  # Gadgets
  'TUI::Gadgets::Calculator::keyChar' => [
    "C", "\x1B","%", "\xF1", 
    "7",  "8",  "9",  "/",
    "4",  "5",  "6",  "*",
    "1",  "2",  "3",  "-",
    "0",  ".",  "=",  "+",
  ],
);

1;
