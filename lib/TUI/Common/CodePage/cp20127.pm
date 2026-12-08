package TUI::Common::CodePage::cp20127;

use strict;
use warnings;

use parent 'TUI::Common::CodePage';

# Fallback for unknown codepages, including CP65001 on the ANSI backend.
# Only the resources changed by the original updateIntlChars are overridden.
our %Lexicon = (
  # View
  'TUI::Views::View::specialChars' =>
    [ '>', '<', '>', '<', ' ', ' ' ],

  # MenuBox
  'TUI::Menus::MenuBox::frameChars' =>
    \(" .-.  '-'  | |  +-+ "),

  # Frame
  'TUI::Views::Frame::frameChars' =>
    \("   ' :.+ '-+.+++   ' |.+ '=+.++ "),
  'TUI::Views::Frame::closeIcon'  => \('[~x~]'),
  'TUI::Views::Frame::zoomIcon'   => \('[~+~]'),
  'TUI::Views::Frame::unZoomIcon' => \('[~-~]'),
  'TUI::Views::Frame::dragIcon'   => \("~-'~"),

  # Indicator
  'TUI::Editors::Indicator::dragFrame'   => \('='),
  'TUI::Editors::Indicator::normalFrame' => \('-'),

  # History
  'TUI::Dialogs::History::icon' => \("|~v~|"),

  # ColorSelector
  'TUI::ColorSel::ColorSelector::icon' => \( '#' ),

  # InputLine
  'TUI::Dialogs::InputLine::rightArrow' => \('>'),
  'TUI::Dialogs::InputLine::leftArrow'  => \('<'),

  # StatusLine
  'TUI::Menus::StatusLine::hintSeparator' => \('| '),

  # ScrollBar
  'TUI::Views::ScrollBar::vChars' => \('^v # '),
  'TUI::Views::ScrollBar::hChars' => \('<> # '),

  # Button
  'TUI::Dialogs::Button::shadows' => \('.#"'),

  # DirListBox
  'TUI::StdDlg::DirListBox::pathDir'   => \("'-+"),
  'TUI::StdDlg::DirListBox::firstDir'  => \("'+-"),
  'TUI::StdDlg::DirListBox::middleDir' => \(" +-"),
  'TUI::StdDlg::DirListBox::lastDir'   => \(" '-"),
  'TUI::StdDlg::DirListBox::graphics'  => \("'+-"),

  # DeskTop
  'TUI::App::DeskTop::defaultBkgrnd' => \(':'),

  # Outline
  'TUI::Outline::OutlineViewer::graphChars' => \(" |+'--+-"),

  # Gadgets
  'TUI::Gadgets::Calculator::keyChar' => [
    "C", "<", "%", "_",
    "7", "8", "9", "/",
    "4", "5", "6", "*",
    "1", "2", "3", "-",
    "0", ".", "=", "+",
  ],
);

1
