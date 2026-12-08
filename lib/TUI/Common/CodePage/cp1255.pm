package TUI::Common::CodePage::cp1255;

use strict;
use warnings;

use parent 'TUI::Common::CodePage::cp125x';

our %Lexicon = (
  'TUI::Views::Frame::frameChars' =>
    \("   ' :.+ '\x96+.+++   ' |.+ '\x97+.++ "),
  'TUI::Views::Frame::closeIcon'  => \('[~x~]'),

  'TUI::Views::ScrollBar::vChars' => \('^v # '),
  'TUI::Views::ScrollBar::hChars' => \('<> # '),
);

1;
