package TUI::Common::CodePage::cp874;

use strict;
use warnings;

use parent 'TUI::Common::CodePage::cp20127';

our %Lexicon = (
  'TUI::Views::Frame::frameChars' =>
    \("   ' :.+ '\x96+.+++   ' |.+ '\x97+.++ "),

  'TUI::Views::Frame::dragIcon' => \("~\x97'~"),
);

1;
