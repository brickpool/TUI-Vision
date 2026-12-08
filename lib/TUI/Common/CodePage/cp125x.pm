package TUI::Common::CodePage::cp125x;

use strict;
use warnings;

use parent 'TUI::Common::CodePage::cp20127';

our %Lexicon = (
  'TUI::Menus::MenuBox::frameChars' =>
    \(" .\x97.  '\x97'  | |  +\x97+ "),

  'TUI::Views::Frame::frameChars' =>
    \("   ' \xA6.+ '\x96+.+++   ' |.+ '\x97+.++ "),
  'TUI::Views::Frame::closeIcon'  => \("[~\xD7~]"),
  'TUI::Views::Frame::unZoomIcon' => \("[~\xB1~]"),
  'TUI::Views::Frame::dragIcon'   => \("~\x97'~"),

  'TUI::Views::ScrollBar::vChars' => \("^v \xA4 "),
  'TUI::Views::ScrollBar::hChars' => \("<> \xA4 "),
);

1;
