use strict;
use warnings;

use Test::More;
use Storable qw( dclone );

BEGIN {
  use_ok 'TUI::Objects::Point';
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Objects::ResourceStream';
  use_ok 'TUI::Views::Const',
    qw( sfActive sfSelected sfFocused sfExposed );
  use_ok 'TUI::Views::View';
  use_ok 'TUI::FormBuilder::Parser';
}

my $ast = TUI::FormBuilder::Parser->new->from_string( <<'FRM' );
Version 1.00
BEGIN Form frmAbout
    Caption = "About"
    Left = 10
    Top = 4
    Width = 40
    Height = 12
END
FRM
my $node     = $ast->{form};
my $original = dclone( $node );

subtest 'TView load transforms the geometry of its node' => sub {
  my $view   = TView->new( bounds => TRect->new() );
  my $stream = new_TResourceStream( $node );
  $view->{cursor} = TPoint->new( x => 2, y => 3 );
  $view->{growMode} = 4;
  $view->{dragMode} = 5;
  $view->{helpCtx} = 99;
  $view->{state} |= sfActive | sfSelected | sfFocused | sfExposed;
  my $state = $view->{state} &
    ~( sfActive | sfSelected | sfFocused | sfExposed );
  my $options = $view->{options};
  my $eventMask = $view->{eventMask};

  is( $view->load( $stream ), $view, 'load returns the same view' );
  is_deeply( $view->{origin}, { x => 10, y => 4 }, 'loads Left and Top' );
  is_deeply( $view->{size}, { x => 40, y => 12 }, 'loads Width and Height' );
  is_deeply( $view->{cursor}, { x => 2, y => 3 }, 'preserves cursor' );
  is( $view->{growMode}, 4, 'preserves growMode' );
  is( $view->{dragMode}, 5, 'preserves dragMode' );
  is( $view->{helpCtx}, 99, 'preserves helpCtx' );
  is( $view->{state}, $state, 'excludes transient state as in write' );
  is( $view->{options}, $options, 'preserves options' );
  is( $view->{eventMask}, $eventMask, 'preserves eventMask' );
  is( $stream->get, undef, 'load consumes all values it provided' );
  is_deeply( $node, $original, 'load leaves the AST unchanged' );
};

subtest 'frmAbout without geometry preserves the view bounds' => sub {
  my $form = TUI::FormBuilder::Parser->new->from_string( <<'FRM' );
Version 1.00
BEGIN Form frmAbout
    Caption = "About"
    BackColor = QBColor(1)
END
FRM
  my $view = TView->new(
    bounds => TRect->new( ax => 1, ay => 2, bx => 6, by => 4 ),
  );
  $view->load( new_TResourceStream( $form->{form} ) );
  is_deeply( $view->{origin}, { x => 1, y => 2 }, 'preserves origin' );
  is_deeply( $view->{size}, { x => 5, y => 2 }, 'preserves size' );
};

subtest 'TView load keeps the geometry of missing properties' => sub {
  my $view = TView->new(
    bounds => TRect->new( ax => 1, ay => 2, bx => 6, by => 4 ),
  );
  $view->load( new_TResourceStream( { properties => { Left => 7 } } ) );

  is_deeply( $view->{origin}, { x => 7, y => 2 }, 'replaces only Left' );
  is_deeply( $view->{size}, { x => 5, y => 2 }, 'keeps the size' );
};

done_testing();
