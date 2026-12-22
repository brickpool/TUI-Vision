package TUI::Visuals::ComboBox;
# ABSTRACT: Editable and list-only combo boxes

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use Exporter 'import';
our @EXPORT = qw( VComboBox new_VComboBox );

use Storable ();
use TUI::toolkit;
use TUI::toolkit::Types qw(
  :is
  :types
);

use TUI::Dialogs::InputLine;
use TUI::Drivers::Const qw(
  :evXXXX
  :kbXXXX
);
use TUI::Drivers::Util qw( ctrlToArrow );
use TUI::Objects::Rect;
use TUI::Visuals::Combo::Box;
use TUI::Visuals::Combo::ListDown::Window ();
use TUI::Visuals::Combo::DropDown::Window ();
use TUI::Visuals::Combo::Simple::Window ();
use TUI::Visuals::Combo::Item;
use TUI::Visuals::Combo::Window;
use TUI::Visuals::Const qw(
  :COMBO_
  cmComboBoxSelectionChanged
  cmComboBoxTextChanged
  maxLineLength
);
use TUI::Views::Const qw(
  cmOK
  ofFirstClick
  :sfXXXX
);
use TUI::Views::Group;
use TUI::Views::Util qw( message );

sub VComboBox() { __PACKAGE__ }
sub name() { 'VComboBox' }
sub new_VComboBox { __PACKAGE__->from( @_ ) }

extends TGroup;

# public attributes
has style  => ( is => 'ro', default => sub { die 'required' } );
has sorted => ( is => 'rw', default => 0 );

# private attributes
has entries       => ( is => 'bare', default => sub { [] } );
has selectedIndex => ( is => 'bare', default => -1 );
has input         => ( is => 'bare' );
has display       => ( is => 'bare' );
has viewer        => ( is => 'bare' );
has popupViewer   => ( is => 'bare' );
has comboItems    => ( is => 'bare' );
has topPosition   => ( is => 'bare', default => 0 );

# private methods
my (
  $refreshList,
  $setText,
  $popupBounds,
  $visibleRows,
  $openPopup,
  $clearSelection
);

sub BUILDARGS {    # \%args (%args)
  state $sig = signature(
    method => 1,
    named => [
      bounds => Object,
      style  => Int,
      sorted => Bool, { optional => 1 },
    ],
    caller_level => +1,
  );
  my ( $class, $args ) = $sig->( @_ );
  return { %$args };
}

sub BUILD {    # void (\%args)
  my ( $self, $args ) = @_;
  assert ( @_ == 2 );
  assert ( is_Object $self );
  assert ( is_HashRef $args );
  $self->{options} |= ofFirstClick;

  assert ( $args->{style} >= COMBO_DROPDOWN
    && $args->{style} <= COMBO_DROPDOWNLIST );
  my $width  = $self->{size}{x};
  my $height = $self->{size}{y};
  assert ( $width >= 4 && $height >= 1 );

  if ( $self->{style} != COMBO_DROPDOWNLIST ) {
    my $inputWidth = $self->{style} == COMBO_DROPDOWN ? $width - 3 : $width;
    $self->{input} = TInputLine->new(
      bounds => TRect->new( ax => 0, ay => 0, bx => $inputWidth, by => 1 ),
      maxLen => maxLineLength,
    );
    $self->insert( $self->{input} );
  }
  if ( $self->{style} != COMBO_SIMPLE ) {
    my $left = $self->{style} == COMBO_DROPDOWN ? $width - 3 : 0;
    $self->{display} = TComboBox->new(
      bounds  => TRect->new( ax => $left, ay => 0, bx => $width, by => 1 ),
      items   => undef, 
      focused => 0,
    );
    $self->insert( $self->{display} );
    $self->{display}{text} = ''
      if $self->{style} == COMBO_DROPDOWNLIST;
    $self->{input}->select()
      if $self->{input};
  }
  else {
    my $window = TUI::Visuals::Combo::Simple::Window->new(
      bounds  => TRect->new( ax => 0, ay => 1, bx => $width, by => $height ),
      items   => undef,
      focused => 0,
    );
    $self->{viewer} = $window->viewer();
    $self->insert( $window );
    $self->{input}->select();
  }
  return;
}

sub from {    # $obj ($bounds, $style)
  state $sig = signature(
    method => 1,
    pos   => [Object, Int],
  );
  my ( $class, @args ) = $sig->( @_ );
  return $class->new( bounds => $args[0], style => $args[1] );
}

sub list {    # $text ($index)
  state $sig = signature(
    method => Object, 
    pos    => [Int],
  );
  my ( $self, $index ) = $sig->( @_ );
  assert ( $index >= 0 && $index < $self->listCount() );
  return $self->{entries}[$index];
}

sub listCount {    # $count ()
  state $sig = signature(
    method => Object, 
    pos    => [],
  );
  my ( $self ) = $sig->( @_ );
  return scalar @{ $self->{entries} };
}

sub listIndex {    # $index (|$index)
  state $sig = signature(
    method => Object, 
    pos    => [
      Int, { optional => 1 },
    ],
  );
  my ( $self, $index ) = $sig->( @_ );
  if ( defined $index ) {
    assert ( $index >= -1 && $index < $self->listCount() );
    $self->{selectedIndex} = $index;
    $self->{viewer}{selectedIndex} = $index if $self->{viewer};
    if ( $index >= 0 ) {
      $self->$setText( $self->{entries}[$index] );
      $self->{viewer}->focusItem( $index ) if $self->{viewer};
      $self->{display}->focusItem( $index )
        if $self->{display} && $self->{style} == COMBO_DROPDOWNLIST;
      if ( !$self->{viewer} && !$self->{popupViewer} ) {
        my $top = $self->topIndex();
        my $rows = $self->$visibleRows();
        $self->topIndex( $index ) if $index < $top;
        $self->topIndex( $index - $rows + 1 )
          if $index >= $top + $rows;
      }
    }
    elsif ( $self->{style} == COMBO_DROPDOWNLIST ) {
      $self->$setText( '' );
    }
    elsif ( $self->{viewer} ) {
      $self->{viewer}->drawView();
    }
  }
  return $self->{selectedIndex};
}

sub text {    # $text (|$text)
  state $sig = signature(
    method => Object, 
    pos    => [
      Str, { optional => 1 },
    ],
  );
  my ( $self, $text ) = $sig->( @_ );
  if ( defined $text ) {
    assert ( $self->{style} != COMBO_DROPDOWNLIST );
    $self->$setText( $text );
    $self->$clearSelection();
  }
  return $self->{input}
    ? $self->{input}{data}
    : $self->{display}{text};
}

sub topIndex {    # $index (|$index)
  state $sig = signature(
    method => Object,
    pos    => [
      Int, { optional => 1 },
    ],
  );
  my ( $self, $index ) = $sig->( @_ );
  my $count = $self->listCount();
  return -1 unless $count;
  if ( defined $index ) {
    assert ( $index >= 0 && $index < $count );
  }
  my $viewer = $self->{popupViewer} || $self->{viewer};
  my $top = defined $index ? $index
    : $viewer ? $viewer->{topItem} : $self->{topPosition};
  my $max = $count - $self->$visibleRows();
  $max = 0 if $max < 0;
  $top = $max if $top > $max;
  $self->{topPosition} = $top;
  if ( $viewer && $viewer->{topItem} != $top ) {
    $viewer->{topItem} = $top;
    $viewer->drawView();
  }
  return $top;
}

sub selStart {    # $start (|$start)
  state $sig = signature(
    method => Object, 
    pos    => [
      Int, { optional => 1 },
    ],
  );
  my ( $self, $start ) = $sig->( @_ );
  return 0
    if $self->{style} == COMBO_DROPDOWNLIST;
  assert ( is_Object $self->{input} );
  my $input = $self->{input};
  if ( defined $start ) {
    assert ( $start >= 0 && $start <= length $input->{data} );
    my $length = $input->{selEnd} - $input->{selStart};
    $input->{selStart} = $start;
    $input->{selEnd} = $start + $length;
    $input->{selEnd} = length $input->{data}
      if $input->{selEnd} > length $input->{data};
    $input->{curPos} = $start;
    $input->drawView();
  }
  return $input->{curPos}
    if $input->{selStart} == $input->{selEnd};
  return $input->{selStart};
}

sub selLength {    # $length (|$length)
  state $sig = signature(
    method => Object, 
    pos    => [
      Int, { optional => 1 },
    ],
  );
  my ( $self, $length ) = $sig->( @_ );
  return 0
    if $self->{style} == COMBO_DROPDOWNLIST;
  assert ( is_Object $self->{input} );
  my $input = $self->{input};
  if ( defined $length ) {
    assert ( $length >= 0 );
    $input->{selEnd} = $input->{selStart} + $length;
    $input->{selEnd} = length $input->{data}
      if $input->{selEnd} > length $input->{data};
    $input->drawView();
  }
  return $input->{selEnd} - $input->{selStart};
}

sub selText {    # $text (|$text)
  state $sig = signature(
    method => Object, 
    pos    => [
      Str, { optional => 1 },
    ],
  );
  my ( $self, $text ) = $sig->( @_ );
  return ''
    if $self->{style} == COMBO_DROPDOWNLIST;
  assert ( is_Object $self->{input} );
  my $input = $self->{input};
  if ( defined $text ) {
    substr( $input->{data}, $input->{selStart},
      $input->{selEnd} - $input->{selStart}, $text );
    $input->{curPos} = $input->{selStart} + length $text;
    $input->{selStart} = $input->{selEnd} = $input->{curPos};
    $self->$clearSelection();
    $input->drawView();
  }
  return substr( $input->{data}, $input->{selStart},
    $input->{selEnd} - $input->{selStart} );
}

sub addItem {    # void ($text, |$index)
  state $sig = signature(
    method => Object, 
    pos    => [
      Str, 
      Int, { optional => 1 },
    ],
  );
  my ( $self, $text, $index ) = $sig->( @_ );
  if ( !defined $index ) {
    $index = $self->listCount();
    if ( $self->{sorted} ) {
      for my $i ( 0 .. $self->listCount() - 1 ) {
        if ( lc $text lt lc $self->{entries}[$i] ) {
          $index = $i;
          last;
        }
      }
    }
  }
  assert ( $index >= 0 && $index <= $self->listCount() );
  splice @{ $self->{entries} }, $index, 0, $text;
  $self->{selectedIndex}++
    if $self->{selectedIndex} >= 0 && $self->{selectedIndex} >= $index;
  $self->$refreshList();
  return;
}

sub removeItem {    # void ($index)
  state $sig = signature(
    method => Object, 
    pos    => [ Int ],
  );
  my ( $self, $index ) = $sig->( @_ );
  assert ( $index >= 0 && $index < $self->listCount() );
  splice @{ $self->{entries} }, $index, 1;
  if ( $self->{selectedIndex} == $index ) {
    $self->$clearSelection();
    $self->$setText( '' ) if $self->{style} == COMBO_DROPDOWNLIST;
  }
  elsif ( $self->{selectedIndex} > $index ) {
    $self->{selectedIndex}--;
  }
  $self->$refreshList();
  return;
}

sub handleEvent {    # void ($event)
  state $sig = signature(
    method => Object, 
    pos    => [Object],
  );
  my ( $self, $event ) = $sig->( @_ );
  SWITCH: for ( $self->{style} ) {
    COMBO_DROPDOWN == $_ and do {
      if ( ( $event->{what} == evMouseDown
          && $self->{display}->mouseInView( $event->{mouse}{where} ) )
        || ( $event->{what} == evKeyDown
          && ( $event->{keyDown}{keyCode} == kbF4
            || ( $event->{keyDown}{controlKeyState} & kbAltShift
              && ( ctrlToArrow( $event->{keyDown}{keyCode} ) == kbDown
                || ctrlToArrow( $event->{keyDown}{keyCode} ) == kbUp ) ) ) )
      ) {
        $self->$openPopup() if $self->focus();
        $self->clearEvent( $event );
        last;
      }

      if ( $event->{what} == evKeyDown && $self->listCount() ) {
        my $keyCode = ctrlToArrow( $event->{keyDown}{keyCode} );
        if ( $keyCode == kbUp || $keyCode == kbDown
          || $keyCode == kbPgUp || $keyCode == kbPgDn
        ) {
          my $index = $self->{selectedIndex};
          if ( $index < 0 ) {
            $index = 0;
          }
          else {
            my $bounds = $self->$popupBounds();
            my $rows = $bounds->{b}{y} - $bounds->{a}{y} - 2;
            $rows = 1 if $rows < 1;
            $index-- if $keyCode == kbUp;
            $index++ if $keyCode == kbDown;
            $index -= $rows if $keyCode == kbPgUp;
            $index += $rows if $keyCode == kbPgDn;
            $index = 0 if $index < 0;
            $index = $self->listCount() - 1
              if $index >= $self->listCount();
          }
          if ( $index != $self->{selectedIndex} ) {
            my $oldText = $self->text();
            $self->listIndex( $index );
            my $textChanged = $self->text() ne $oldText;
            message( $self->{owner}, evBroadcast, cmComboBoxSelectionChanged,
              $self ) if $self->{owner};
            message( $self->{owner}, evBroadcast, cmComboBoxTextChanged,
              $self ) if $textChanged && $self->{owner};
          }
          $self->clearEvent( $event );
          last;
        }
      }

      my $oldText = $self->{input}{data};
      $self->SUPER::handleEvent( $event );
      if ( $self->{input}{data} ne $oldText ) {
        $self->$clearSelection();
        message( $self->{owner}, evBroadcast, cmComboBoxTextChanged, $self )
          if $self->{owner};
      }
      last;
    };

    COMBO_SIMPLE == $_ and do {
      my $input = $self->{input};
      my $viewer = $self->{viewer};
      my $oldText = $input->{data};
      my $oldFocused = $viewer->{focused};
      my $listClick = $event->{what} == evMouseDown
        && $viewer->mouseInView( $event->{mouse}{where} );
      my $navigateList = false;
      my $editText = false;

      if ( $event->{what} == evKeyDown ) {
        my $keyCode = ctrlToArrow( $event->{keyDown}{keyCode} );
        $navigateList = $self->listCount()
          && ( $keyCode == kbUp || $keyCode == kbDown
            || $keyCode == kbPgUp || $keyCode == kbPgDn );
        $editText = $keyCode == kbBack || $keyCode == kbDel
          || $event->{keyDown}{charScan}{charCode} >= ord ' ';
        my $focusText = $editText || $keyCode == kbLeft || $keyCode == kbRight
          || $keyCode == kbHome || $keyCode == kbEnd;

        if ( $navigateList ) {
          my ( $pos, $firstPos ) = @$input{ qw( curPos firstPos ) };
          my $inputSelected = $input->getState( sfSelected );
          $viewer->{owner}->select();
          if ( $inputSelected ) {
            # TInputLine resets its cursor when its selection is cleared.
            @$input{ qw( curPos firstPos selStart selEnd anchor ) } =
              ( $pos, $firstPos, $pos, $pos, -1 );
            if ( $self->{selectedIndex} == -1 ) {
              $viewer->focusItem( 0 );
              $self->clearEvent( $event );
            }
          }
        }
        elsif ( $focusText && !$input->getState( sfSelected ) ) {
          my @selection =
            @$input{ qw( curPos firstPos selStart selEnd anchor ) };
          $input->select();
          # Keep the editing position instead of selecting all text.
          @$input{ qw( curPos firstPos selStart selEnd anchor ) } = @selection;
          $input->drawView();
        }
      }

      $self->SUPER::handleEvent( $event );
      if ( $input->{data} ne $oldText || $editText ) {
        $self->$clearSelection();
      }
      my $selectionChanged = $self->listCount()
        && ( $listClick || $viewer->{focused} != $oldFocused
          || ( $navigateList
            && $viewer->{focused} != $self->{selectedIndex} ) );
      if ( $selectionChanged ) {
        $self->listIndex( $viewer->{focused} );
      }
      my $textChanged = $input->{data} ne $oldText;
      if ( $selectionChanged ) {
        message( $self->{owner}, evBroadcast, cmComboBoxSelectionChanged,
          $self );
      }
      message( $self->{owner}, evBroadcast, cmComboBoxTextChanged, $self )
        if $textChanged && $self->{owner};
      last;
    };

    COMBO_DROPDOWNLIST == $_ and do {
      if ( ( $event->{what} == evMouseDown
          && $self->{display}->mouseInView( $event->{mouse}{where} ) )
        || ( $event->{what} == evKeyDown
          && ( $event->{keyDown}{keyCode} == kbF4
            || ( $event->{keyDown}{controlKeyState} & kbAltShift
              && ( ctrlToArrow( $event->{keyDown}{keyCode} ) == kbDown
                || ctrlToArrow( $event->{keyDown}{keyCode} ) == kbUp ) )
            || ( $event->{keyDown}{charScan}{charCode} == ord ' '
              && !( $event->{keyDown}{controlKeyState}
                & ( kbAltShift | kbCtrlShift ) ) ) ) )
      ) {
        $self->$openPopup() if $self->focus();
        $self->clearEvent( $event );
        last;
      }

      if ( $event->{what} == evKeyDown ) {
        my $keyCode = ctrlToArrow( $event->{keyDown}{keyCode} );
        my $charCode = $event->{keyDown}{charScan}{charCode};
        my $character = chr $charCode;
        my $navigate = $keyCode == kbUp || $keyCode == kbDown
          || $keyCode == kbLeft || $keyCode == kbRight
          || $keyCode == kbPgUp || $keyCode == kbPgDn
          || $keyCode == kbHome || $keyCode == kbEnd;
        my $search = $character =~ /\A[A-Za-z0-9]\z/
          && !( $event->{keyDown}{controlKeyState}
            & ( kbAltShift | kbCtrlShift ) );
        if ( $navigate || $search ) {
          my $index;
          if ( $self->listCount() ) {
            if ( $search ) {
              $index = $self->_findNext( $self->{selectedIndex}, $character );
            }
            elsif ( $keyCode == kbHome ) {
              $index = 0;
            }
            elsif ( $keyCode == kbEnd ) {
              $index = $self->listCount() - 1;
            }
            elsif ( $self->{selectedIndex} < 0 ) {
              $index = 0;
            }
            else {
              $index = $self->{selectedIndex};
              my $bounds = $self->$popupBounds();
              my $rows = $bounds->{b}{y} - $bounds->{a}{y} - 2;
              $rows = 1 if $rows < 1;
              $index-- if $keyCode == kbUp || $keyCode == kbLeft;
              $index++ if $keyCode == kbDown || $keyCode == kbRight;
              $index -= $rows if $keyCode == kbPgUp;
              $index += $rows if $keyCode == kbPgDn;
              $index = 0 if $index < 0;
              $index = $self->listCount() - 1
                if $index >= $self->listCount();
            }
          }
          if ( defined $index && $index != $self->{selectedIndex} ) {
            $self->listIndex( $index );
            message( $self->{owner}, evBroadcast, cmComboBoxSelectionChanged,
              $self ) if $self->{owner};
          }
          $self->clearEvent( $event );
        }
        elsif ( $keyCode == kbBack || $keyCode == kbDel ) {
          $self->clearEvent( $event );
        }
        last;
      }

      $self->SUPER::handleEvent( $event );
      last;
    };
  } #/ SWITCH: for ( $self->{style} )
  return;
}

sub setState {    # void ($aState, $enable)
  state $sig = signature(
    method => Object,
    pos    => [PositiveOrZeroInt, Bool],
  );
  my ( $self, $aState, $enable ) = $sig->( @_ );
  if ( $self->{viewer} && $aState == sfFocused && $enable
    && !$self->{input}->getState( sfSelected )
  ) {
    $self->{input}->select();
  }
  $self->SUPER::setState( $aState, $enable );
  if ( $self->{viewer} && ( $aState == sfFocused || $aState == sfActive ) ) {
    my $window = $self->{viewer}{owner};
    my $active = $self->getState( sfFocused | sfActive )
              && $window->getState( sfSelected ) ? true : false;
    $window->setState( sfActive, $active )
      if $window->getState( sfActive ) != $active;
  }
  if ( $self->{input} && $self->{input}->getState( sfSelected ) ) {
    if ( $aState == sfFocused ) {
      $self->{input}->selectAll( $enable );
    }
    elsif ( ( $aState == sfSelected && !$enable )
      || ( $aState == sfActive && $enable
        && !$self->getState( sfFocused ) )
    ) {
      $self->{input}->selectAll( false );
    }
  }
  return;
}

sub _findNext {    # $index|undef ($start, $character)
  my ( $self, $start, $character ) = @_;
  assert ( @_ == 3 );
  assert ( is_Object $self );
  assert ( is_Int $start );
  assert ( is_Str $character && length $character == 1 );
  my $count = $self->listCount();
  for my $offset ( 1 .. $count ) {
    my $index = ( $start + $offset ) % $count;
    if ( lc substr( $self->list( $index ), 0, 1 ) eq lc $character ) {
      return $index;
    }
  }
  return;
}

$setText = sub {    # void ($self, $text)
  my ( $self, $text ) = @_;
  assert ( @_ == 2 );
  assert ( is_Object $self );
  assert ( is_Str $text );
  if ( $self->{input} ) {
    my $input = $self->{input};
    $input->{data} = $text;
    $input->{curPos} = length $text;
    $input->{firstPos} = 0;
    $input->{selStart} = $input->{selEnd} = $input->{curPos};
    $input->drawView();
  }
  elsif ( $self->{display} ) {
    $self->{display}{text} = $text;
    $self->{display}->drawView();
  }
  return;
};

$clearSelection = sub {    # void ($self)
  my ( $self ) = @_;
  assert ( @_ == 1 );
  assert ( is_Object $self );
  $self->{selectedIndex} = -1;
  if ( $self->{viewer} ) {
    $self->{viewer}{selectedIndex} = -1;
    $self->{viewer}->drawView();
  }
  return;
};

$refreshList = sub {    # void ($self)
  my ( $self ) = @_;
  assert ( @_ == 1 );
  assert ( is_Object $self );
  my $items;
  for ( my $i = $#{ $self->{entries} }; $i >= 0; $i-- ) {
    $items = TComboItem->new(
      text  => $self->{entries}[$i], 
      value => $i, 
      next  => $items,
    );
  }
  $self->{comboItems} = $items;
  if ( $self->{viewer} ) {
    $self->{viewer}{items} = $items;
    $self->{viewer}{selectedIndex} = $self->{selectedIndex};
    $self->{viewer}->setRange( scalar @{ $self->{entries} } );
    $self->{viewer}->focusItem( $self->{selectedIndex} )
      if $self->{selectedIndex} >= 0;
    $self->{viewer}{topItem} = 0 unless $self->listCount();
    $self->{viewer}->drawView();
  }
  if ( $self->listCount() ) {
    $self->topIndex();
  }
  else {
    $self->{topPosition} = 0;
  }
  if ( $self->{display} && $self->{style} == COMBO_DROPDOWNLIST ) {
    $self->{display}->newList( $items, $self->{selectedIndex} );
    if ( $self->{selectedIndex} < 0 ) {
      $self->{display}{text} = '';
      $self->{display}->drawView();
    }
  }
  return;
};

$popupBounds = sub {    # $bounds ($self)
  my ( $self ) = @_;
  assert ( @_ == 1 );
  assert ( is_Object $self );
  my $bounds = $self->getBounds();
  $bounds->{a}{y}++;
  my $rows = $self->listCount() < 8 ? $self->listCount() : 8;
  $bounds->{b}{y} = $bounds->{a}{y} + $rows + 2;
  $bounds->intersect( $self->{owner}->getExtent() ) if $self->{owner};
  return $bounds;
};

$visibleRows = sub {    # $rows ($self)
  my ( $self ) = @_;
  assert ( @_ == 1 );
  assert ( is_Object $self );
  my $viewer = $self->{popupViewer} || $self->{viewer};
  my $rows;
  if ( $viewer ) {
    $rows = $viewer->{size}{y};
  }
  else {
    my $bounds = $self->$popupBounds();
    $rows = $bounds->{b}{y} - $bounds->{a}{y} - 2;
  }
  return $rows > 0 ? $rows : 1;
};

$openPopup = sub {    # void ($self)
  my ( $self ) = @_;
  assert ( @_ == 1 );
  assert ( is_Object $self );
  # DropDown would be raised here, before reading or building the list.
  return
    unless $self->listCount() && $self->{owner};
  my $bounds = $self->$popupBounds();
  my $class = $self->{style} == COMBO_DROPDOWN
            ? 'TUI::Visuals::Combo::DropDown::Window'
            : 'TUI::Visuals::Combo::ListDown::Window';
  my $window = $class->new(
    bounds => $bounds, items => $self->{comboItems},
    focused => $self->{selectedIndex},
  );
  $window->{combo} = $self;
  my $top = $self->topIndex();
  $self->{popupViewer} = $window->viewer();
  $self->topIndex( $top );
  if ( $self->{style} == COMBO_DROPDOWN ) {
    $window->{inputState} = [
      @{ $self->{input} }{ qw( curPos firstPos selStart selEnd anchor ) }
    ];
  }
  my $result = $self->{owner}->execView( $window );
  if ( $result == cmOK ) {
    my $oldText = $self->text();
    $self->listIndex( $window->getSelection() );
    my $textChanged = $self->{style} == COMBO_DROPDOWN
      && $self->text() ne $oldText;
    message( $self->{owner}, evBroadcast, cmComboBoxSelectionChanged, $self );
    message( $self->{owner}, evBroadcast, cmComboBoxTextChanged, $self )
      if $textChanged && $self->{owner};
  }
  elsif ( $self->{style} == COMBO_DROPDOWN ) {
    @{ $self->{input} }{ qw( curPos firstPos selStart selEnd anchor ) } =
      @{ $window->{inputState} };
    $self->{input}->drawView();
  }
  my $deferred = $window->{deferredEvent};
  $self->$clearSelection() if $deferred && $window->{deferredEdit};
  $self->topIndex();
  delete $self->{popupViewer};
  $self->destroy( $window );
  $self->putEvent( $deferred ) if $deferred;
  return;
};


sub write :method {    # void ($os)
  state $sig = signature(
    method => Object,
    pos  => [Object],
  );
  my ( $self, $os ) = $sig->( @_ );
  $self->SUPER::write( $os );
  $os->put(
    $self->{style},
    $self->{sorted},
    $self->{entries},
    $self->{selectedIndex},
    $self->{input},
    $self->{display},
    $self->{viewer},
  );
  return;
}

sub read :method {    # $self ($is)
  state $sig = signature(
    method => Object,
    pos  => [Object],
  );
  my ( $self, $is ) = $sig->( @_ );
  $self->SUPER::read( $is );
  $self->{style}         = $is->get();
  $self->{sorted}        = $is->get();
  $self->{entries}       = $is->get();
  $self->{selectedIndex} = $is->get();
  $self->{input}         = $is->get();
  $self->{display}       = $is->get();
  $self->{viewer}        = $is->get();
  $self->$refreshList();
  if ( !$self->{viewer} && $self->{selectedIndex} >= 0 ) {
    my $rows = $self->$visibleRows();
    $self->{topPosition} = $self->{selectedIndex} - $rows + 1
      if $self->{selectedIndex} >= $rows;
  }
  return $self;
}

sub build {    # $obj ()
  my ( $class ) = @_;
  assert ( @_ == 1 );
  assert ( is_Str $class );
  assert ( Storable::is_retrieving );
  return $class->new(
    # TView::read replaces these valid placeholder bounds with the stored size.
    bounds => TRect->new( ax => 0, ay => 0, bx => 4, by => 2 ), 
    style  => COMBO_DROPDOWN,
  );
}

1;

__END__

=pod

=head1 NAME

TUI::Visuals::ComboBox - Editable and list-only combo boxes

=head1 HIERARCHY

  TObject
    TView
      TGroup
        VComboBox

=head1 SYNOPSIS

  use TUI::Objects;
  use TUI::Visuals;

  my $combo = new_VComboBox( new_TRect( 2, 2, 22, 7 ), COMBO_DROPDOWN );
  $combo->addItem( 'Alpha' );
  $combo->listIndex( 0 );

=head1 DESCRIPTION

C<VComboBox> combines a text field and a list of choices. Style C<0> has an
editable text field and a drop-down list. Style C<1> has an editable text field
above a permanently visible list. Style C<2> is a drop-down list without an
editable text field; its displayed text is read-only.

All styles assert bounds at least four columns wide and one row high. In style
C<1>, the input occupies the first row; the remaining bounds are used for an
embedded list window with its frame and vertical scrollbar. The window
inherits C<TWindow>'s size limits, but its constructor does not enforce them.

=head2 Commonly Used Features

Add entries with C<addItem>, optionally enable case-insensitive sorted
insertion with C<sorted>, and read or set the current selection with
C<listIndex>. Styles C<0> and C<1> also allow editing the text and selecting
text ranges. A list selection made by the user broadcasts
C<cmComboBoxSelectionChanged>. In these editable styles, a user action that
changes the text also broadcasts C<cmComboBoxTextChanged>. If both apply, the
selection broadcast comes first. The text broadcast carries the combo box as
C<infoPtr>. Programmatic changes do not send the text broadcast.

In style C<0>, Up, Down, Page Up, and Page Down select entries without opening
the list. F4, Alt-Up, and Alt-Down toggle the popup. Navigation in the popup
updates the selection immediately; Home and End select the first and last
entries. Escape closes the popup without undoing a live selection. Editing,
Left, Right, Tab, and Shift-Tab close the popup and pass the key on.

In style C<1>, Up, Down, Page Up, and Page Down navigate from the current
C<listIndex>. From the text field, if there is no selection and the list is
not empty, any of these keys selects the first entry. Typing, editing keys,
Left, Right, Home, and End return focus to the text field. Tab and Shift-Tab
move between the combo box and other dialog controls.

In style C<2>, Left and Right navigate like Up and Down, and Home and End
select the first and last entries. ASCII letters and digits search cyclically
by initial character, ignoring case. Space opens the popup when closed;
while open, it searches for an entry beginning with a space. Backspace and
Delete do not change the selection.

=head1 ATTRIBUTES

=over 4

=item C<style>

Read-only style: C<COMBO_DROPDOWN> (C<0>) for editable text with a drop-down,
C<COMBO_SIMPLE> (C<1>) for editable text with a visible list, or
C<COMBO_DROPDOWNLIST> (C<2>) for a read-only drop-down list. These constants
are exported by L<TUI::Visuals::Const> and L<TUI::Visuals>.

=item C<sorted>

Read/write Boolean controlling sorted insertion when C<addItem> is called
without an explicit position. Sorting is case-insensitive. Changing this
attribute does not reorder entries already in the list.

=back

=head1 CONSTRUCTOR

=head2 C<new>

  my $combo = VComboBox->new(
    bounds => $rect,
    style  => COMBO_DROPDOWN,
    sorted => 1,  # optional
  );

Creates a combo box with the given bounds and style. C<sorted> defaults to
false.

=head2 C<new_VComboBox>

  my $combo = new_VComboBox( $rect, $style );

Creates a combo box using positional bounds and style arguments.

=head1 METHODS

=head2 C<addItem>

  $combo->addItem( $text );
  $combo->addItem( $text, $position );

Adds an entry at the supplied position, or at the end of the list. If no
position is supplied and C<sorted> is true, the entry is inserted before the
first case-insensitively greater entry. Supplying a position overrides sorted
insertion. The position must be between C<0> and C<listCount>, inclusive.

=head2 C<list>

  my $text = $combo->list( $index );

Returns the entry at the zero-based index, which must be less than
C<listCount>.

=head2 C<listCount>

  my $count = $combo->listCount();

Returns the number of entries.

=head2 C<listIndex>

  my $index = $combo->listIndex();
  $combo->listIndex( $index );

Gets or sets the selected entry index. The setter accepts C<-1> to clear the
selection, or an index from C<0> through the last entry. Selecting an entry
updates the displayed text. Setting C<-1> leaves editable text unchanged;
style C<2> clears its displayed text.

=head2 C<removeItem>

  $combo->removeItem( $index );

Removes the entry at the given index. Removing the selected entry clears the
selection; the editable text remains unchanged, while style C<2> clears its
displayed text. Removing an earlier entry adjusts the selected index. The index
must be between C<0> and one less than C<listCount>.

=head2 C<selLength>

  my $length = $combo->selLength();
  $combo->selLength( $length );

Gets or sets the length of the selected text in styles C<0> and C<1>; the
range is clipped to the current text. In style C<2>, it returns C<0> and
ignores assignments.

=head2 C<selStart>

  my $start = $combo->selStart();
  $combo->selStart( $start );

Gets or sets the start of the selected text in styles C<0> and C<1>. The
position must be between C<0> and the length of the text, inclusive. In style
C<2>, it returns C<0> and ignores assignments.

=head2 C<selText>

  my $selected = $combo->selText();
  $combo->selText( $replacement );

Gets the selected text or replaces it. In styles C<0> and C<1>, editing the
text clears the selected list index. In style C<2>, reading returns an empty
string and replacement is ignored.

=head2 C<text>

  my $text = $combo->text();
  $combo->text( $text );

Gets or sets the displayed text. Setting text is available in styles C<0> and
C<1> and clears the selected list index. In style C<2>, text is read-only.

=head2 C<topIndex>

  my $top = $combo->topIndex();
  $combo->topIndex( $index );

Gets or sets the first visible list item without changing the selection. The
index is limited to the last position that fills the visible list. An empty
list returns C<-1> and ignores assignments. With a nonempty list, an index
outside the list is invalid. The popup styles retain the position when closed,
but do not serialize it.

=head1 SEE ALSO

L<TGroup|TUI::Views::Group>,
L<TComboBox|TUI::Visuals::Combo::Box>,
L<TComboItem|TUI::Visuals::Combo::Item>,
L<TComboViewer|TUI::Visuals::Combo::Viewer>,
L<TComboWindow|TUI::Visuals::Combo::Window>,
L<TUI::Visuals::Const>

=head1 AUTHORS

=over

=item * Borland International (original Turbo Vision design)

=item * J. Schneider <brickpool@cpan.org> (Perl implementation and maintenance)

=back

=head1 COPYRIGHT AND LICENSE

Copyright (c) 1990-1994, 1997 by Borland International

Copyright (c) 2026 the L</AUTHORS> as listed above.

This software is licensed under the MIT license (see the LICENSE file, which is
part of the distribution).

=cut
