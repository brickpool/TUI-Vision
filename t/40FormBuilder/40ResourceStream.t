use strict;
use warnings;

use Test::More;
use TUI::Objects;
use TUI::Objects::Streamable;
use TUI::FormBuilder::Parser;

my $ast = TUI::FormBuilder::Parser->new->from_string( <<'FRM' );
Version 1.00
BEGIN Form frmAbout
    Caption = "About"
    BackColor = QBColor(1)
    BEGIN CommandButton cmdOK
        Caption = "&OK"
    END
END
FRM

my $node = $ast->{form};
my $stream = new_TResourceStream( $node );
isa_ok( $stream, TStream );

is( $stream->read, $node, 'read returns the source node itself' );
is( $stream->read->{name}, 'frmAbout', 'read exposes the form name' );
is( $stream->read->{properties}{Caption}, 'About',
  'read exposes form properties' );
is( $stream->read->{children}[0]{properties}{Caption}, '&OK',
  'read exposes nested nodes' );

is( $stream->put( 1, 'About' ), $stream, 'put returns the stream' );
is( $stream->get, 1, 'get consumes the first provided value' );
$stream->put( '&OK' );
is( $stream->read, $node, 'read does not consume queued values or the AST' );
is( $stream->get, 'About', 'get consumes the next provided value' );
is( $stream->get, '&OK', 'put appends after a partial get' );
is( $stream->get, undef, 'the transformed-value queue is empty' );
is( $stream->read->{properties}{BackColor}, 'QBColor(1)',
  'the AST remains accessible after consuming the queue' );

for my $groups ( [ [qw( A B C D )] ], [ ['A'], [qw( B C )], [], ['D'] ],
  [ map { [$_] } qw( A B C D ) ] )
{
  $stream->put( @$_ ) for @$groups;
  is_deeply( [ map { $stream->get } 1 .. 4 ], [qw( A B C D )],
    'reads in write order regardless of put grouping' );
}

my $child = $node->{children}[0];
my $child_stream = TResourceStream->new( $child );
is( $child_stream->read, $child, 'another stream can use a child node' );
is( $stream->read, $node, 'streams retain independent source nodes' );

my $object = bless { str => 'shared' }, TStreamable;
$stream->put( 10, $object, 20, $object );
isa_ok( $stream->[1], TStream->ptObject );
isa_ok( $stream->[3], TStream->ptIndexed );
is( ${ $stream->[3] }, $stream->[1][0],
  'ptIndexed contains the id of the first object' );
is( $stream->get, 10, 'first scalar is read first' );
my $first = $stream->get;
isa_ok( $first, TStreamable );
is( $first->{str}, 'shared', 'restores the first streamable' );
is( $stream->get, 20, 'middle scalar retains its position' );
is( $stream->get, $first, 'put($o, $o) restores the same instance twice' );
is( $stream->get, undef, 'the stream is empty' );

for my $invalid ( undef, [], 'frmAbout' ) {
  my $ok = eval { TResourceStream->new( $invalid ); 1 };
  ok( !$ok, 'rejects a non-hash source' );
  like( $@, qr/requires one FRM AST node/, 'reports the invalid source' );
}

done_testing();
