use strict;
use warnings;

use Test::More;

BEGIN {
  use_ok 'TUI::Visuals::Const', qw(
    :cmXXXX :COMBO_
  );
}

is( cmFileFocused, TUI::StdDlg::Const::cmFileFocused(),
  'cmFileFocused uses the standard-dialog constant' );
is( cmDirSelected, 1002, 'cmDirSelected preserves its value' );
is( cmNewList, 1003, 'cmNewList preserves its value' );
is( cmNewSpec, 1004, 'cmNewSpec preserves its value' );
is( cmSelected, 1005, 'cmSelected preserves its value' );

done_testing();
