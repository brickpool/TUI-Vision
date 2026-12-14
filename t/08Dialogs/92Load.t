use strict;
use warnings;

use Test::More;
use Storable qw( dclone freeze thaw );

BEGIN {
  use_ok 'TUI::Objects::Point';
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Objects::ResourceStream';
  use_ok 'TUI::Dialogs::Const', qw( bfDefault bfNormal );
  use_ok 'TUI::Views::Const', qw( sfDisabled sfActive sfFocused );
  use_ok 'TUI::Views::CommandSet';
  use_ok 'TUI::Views::View';
  use_ok 'TUI::Dialogs::Button';
  use_ok 'TUI::FormBuilder::Parser';
}

my $ast = TUI::FormBuilder::Parser->new->from_string( <<'FRM' );
Version 1.00
BEGIN Form frmAbout
    Caption = "About"
    BEGIN CommandButton cmdOK
        Caption = "&OK && Close"
        Default = -1
        Left = 14
        Top = 9
        Width = 12
        Height = 2
    END
END
FRM
my $node     = $ast->{form}{children}[0];
my $original = dclone( $ast );

# The shell carries the defaults that TButton::build() uses.
my $newShell = sub {
  return TButton->new(
    bounds  => TRect->new(),
    title   => '',
    command => 0,
    flags   => 0,
  );
};

subtest 'nested load delivers the values of each class level' => sub {
  my $button = $newShell->();
  my $stream = new_TResourceStream( $node );

  is( $button->load( $stream ), $button, 'load returns the same button' );
  is_deeply( $button->{origin}, { x => 14, y => 9 },
    'TView level receives the origin' );
  is_deeply( $button->{size}, { x => 12, y => 2 },
    'TView level receives the size' );
  is( $button->{title}, '~O~K & Close',
    'TButton level receives the converted caption' );
  is( $button->{flags}, bfDefault, 'TButton level receives the flags' );
  ok( $button->{amDefault}, 'TButton level derives amDefault' );
  is( $stream->get, undef, 'all provided values are consumed' );
  is_deeply( $ast, $original, 'load leaves the AST unchanged' );
};

subtest 'base level values do not leak into the derived level' => sub {
  my $button = $newShell->();
  $button->load( new_TResourceStream( {
    properties => { Caption => 'Help', Default => 0, Width => 10 },
  } ) );

  is( $button->{title}, 'Help', 'title is not taken from the base level' );
  is( $button->{flags}, bfNormal, 'flags are not taken from the base level' );
  is_deeply( $button->{size}, { x => 10, y => 0 },
    'size is not taken from the derived level' );
};

subtest 'load and Storable read initialize the same values' => sub {
  local $TUI::Views::View::curCommandSet = TCommandSet->new();
  local $TUI::Views::View::commandSetChanged = 0;
  my $command = 42;
  my $button = $newShell->();
  $button->{command} = $command;
  $button->{cursor} = TPoint->new( x => 3, y => 1 );
  $button->{growMode} = 3;
  $button->{dragMode} = 5;
  $button->{helpCtx} = 123;
  $button->{state} |= sfActive | sfFocused;

  $button->load( new_TResourceStream( $node ) );
  ok( $button->{state} & sfDisabled, 'disabled command disables button' );
  is( $button->{state} & ( sfActive | sfFocused ), 0,
    'transient state is excluded as in write' );
  is( $button->{command}, $command, 'load preserves the command' );
  is_deeply( $button->{cursor}, { x => 3, y => 1 }, 'load preserves cursor' );
  is( $button->{growMode}, 3, 'load preserves growMode' );
  is( $button->{dragMode}, 5, 'load preserves dragMode' );
  is( $button->{helpCtx}, 123, 'load preserves helpCtx' );

  my $restored = thaw( freeze( $button ) );
  for my $field ( qw( origin size cursor growMode dragMode helpCtx state
                      options eventMask title command flags amDefault ) ) {
    is_deeply( $restored->{$field}, $button->{$field},
      "Storable read and load agree on $field" );
  }

  TView->enableCommand( $command );
  $button->load( new_TResourceStream( $node ) );
  ok( !( $button->{state} & sfDisabled ),
    'enabled command clears the disabled state' );
  $restored = thaw( freeze( $button ) );
  is( $restored->{state}, $button->{state},
    'Storable read also clears the disabled state' );
};

done_testing();
