package TUI::Common::CodePage::cp65001;

use strict;
use warnings;
use utf8;

use parent 'TUI::Common::CodePage::cp20127';

our %Lexicon = (
  # View
  'TUI::Views::View::specialChars' =>
    [ '»', '«', '→', '←', ' ', ' ' ],

  # MenuBox
  'TUI::Menus::MenuBox::frameChars' =>
    \(" ┌─┐  └─┘  │ │  ├─┤ "),

  # Frame
  'TUI::Views::Frame::frameChars' =>
    \("   └ │┌ ├ ┘─┐"
    . "   ╘ ║╕╒ ╛╞╡╓╖╔╚ "),
  'TUI::Views::Frame::closeIcon'  => \('[~■~]'),
  'TUI::Views::Frame::zoomIcon'   => \("[~↑~]"),
  'TUI::Views::Frame::unZoomIcon' => \("[~↕~]"),
  'TUI::Views::Frame::dragIcon'   => \("~─┘~"),

  # Indicator
  'TUI::Editors::Indicator::dragFrame'   => \("═"),
  'TUI::Editors::Indicator::normalFrame' => \("─"),

  # History
  'TUI::Dialogs::History::icon' => \("▐~↓~▌"),

  # ColorSelector
  'TUI::ColorSel::ColorSelector::icon' => \("█"),

  # InputLine
  'TUI::Dialogs::InputLine::rightArrow' => \("▶"),
  'TUI::Dialogs::InputLine::leftArrow'  => \("◀"),

  # StatusLine
  'TUI::Menus::StatusLine::hintSeparator' => \("│ "),

  # ScrollBar
  'TUI::Views::ScrollBar::vChars' => \("▲▼▒■▓"),
  'TUI::Views::ScrollBar::hChars' => \("◀▶▒■▓"),

  # Button
  'TUI::Dialogs::Button::shadows' => \("▄█▀"),

  # DirListBox
  'TUI::StdDlg::DirListBox::pathDir'   => \("└─┬"),
  'TUI::StdDlg::DirListBox::firstDir'  => \("└┬─"),
  'TUI::StdDlg::DirListBox::middleDir' => \(" ├─"),
  'TUI::StdDlg::DirListBox::lastDir'   => \(" └─"),
  'TUI::StdDlg::DirListBox::graphics'  => \("└├─"),

  # DeskTop
  'TUI::App::DeskTop::defaultBkgrnd' => \("░"),

  # Outline
  'TUI::Outline::OutlineViewer::graphChars' =>
    \(" │├└──+─"),
  
  # Gadgets
  'TUI::Gadgets::Calculator::keyChar' => [
    "C", "←", "%", "±",
    "7", "8", "9", "/",
    "4", "5", "6", "*",
    "1", "2", "3", "-",
    "0", ".", "=", "+",
  ],
);

1;
