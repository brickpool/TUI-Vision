package TUI::Common::I18N::de;
# ABSTRACT: German localization for TUI::Vision

use strict;
use warnings;
use utf8;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use parent 'TUI::Common::I18N';

our %Lexicon = (
  _AUTO => 1,

  # ColorSel
  'Highlight' => 'Hervorgehoben',
  'Underline' => 'Unterstrichen',
  'Inverse'   => 'Invertiert',

  'Colors'       => 'Farben',
  '~G~roup'      => '~~G~~ruppe',
  '~I~tem'       => '~~E~~intrag',
  '~F~oreground' => '~~V~~ordergr.',
  '~B~ackground' => '~~H~~intergr.',
  'Color'        => 'Farbe',
  'Cancel'       => 'Abbruch',

  # Validate
  "Error in picture format.\n %s"   => "Fehler im Paradox-Format.\n %s",
  "Invalid character in input"      => "Ungültiges Zeichen in der Eingabe",
  "Value not in the range %d to %d" => "Wert nicht im Bereich von %d bis %d",
  "Input is not in list of valid strings"
    => "Eingabe ist nicht in der Liste der gültigen Zeichenketten",

  # Views
  '<empty>' => '<leer>',

  # Help
  'Help' => 'Hilfe',
  "\n No help available in this context."
    => "\n Keine Hilfe in diesem Kontext verfügbar.",

  # Editors
  'Clipboard' => 'Zwischenablage',
  'Untitled'  => 'Unbenannt',

  # StdDlg
  'Too many files.' => 'Zu viele Dateien.',

  # App
  '~Alt-X~ Exit' => '~~Alt-X~~ Beenden',

  # MsgBox
  '~Y~es'   => '~~J~~a',
  '~N~o'    => '~~N~~ein',
  'Warning' => 'Warnung',
  'Error'   => 'Fehler',
  'Confirm' => 'Bestätigung',

  # StdDlg
  'Change Directory'  => 'Verzeichnis wechseln',
  'Directory ~n~ame'  => 'Verz. ~~n~~ame',
  'Directory ~t~ree'  => 'Verz. ~~b~~aum',
  '~C~hdir'           => 'Än~~d~~ern',
  '~R~evert'          => '~~Z~~urück',
  'Drives'            => 'Laufwerke',
  'Invalid directory' => 'Ungültiges Verzeichnis',

  '~F~iles'                    => '~~D~~ateien',
  '~O~pen'                     => 'Ö~~f~~fnen',
  '~R~eplace'                  => '~~E~~rsetzen',
  '~C~lear'                    => '~~L~~öschen',
  'Invalid drive or directory' => 'Ungültiges Laufwerk oder Verzeichnis',
  'Invalid file name.'         => 'Ungültiger Dateiname.',

  'p' => '',
  'a' => '',

  'May' => 'Mai',
  'Oct' => 'Okt',
  'Dec' => 'Dez',

  # Drivers
  '~Enter~ Retry  ~Esc~ Cancel' => '~~Enter~~ Wiederholen  ~~Esc~~ Abbrechen',

  # Gadgets
  'ASCII Chart' => 'ASCII-Tabelle',

  'Calculator' => 'Taschenrechner',

  'Event Viewer'           => 'Ereignisanzeige',
  'Event Viewer (Stopped)' => 'Ereignisanzeige (gestoppt)',

  'Su'       => 'So',
  'Tu'       => 'Di',
  'We'       => 'Mi',
  'Th'       => 'Do',
  'January'  => 'Januar',
  'February' => 'Februar',
  'March'    => 'März',
  'May'      => 'Mai',
  'June'     => 'Juni',
  'July'     => 'Juli',
  'October'  => 'Oktober',
  'December' => 'Dezember',
  'Calendar' => 'Kalender',

  'Mouse options'               => 'Mausoptionen',
  '~M~ouse double click'        => '~~M~~aus Doppelklick',
  'Fast       Medium      Slow' => 'Schnell    Mittel   Langsam',
  '~R~everse mouse buttons'     => 'Maustasten ~~u~~mkehren',

  'Move' => 'Zug',

  '  Char: %1 Decimal: %2 Hex %3     ' =>
  ' Zeichen: %1 Dezimal: %2 Hex %3   ',
  
);

1
