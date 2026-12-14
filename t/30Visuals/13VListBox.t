use strict;
use warnings;

use Test::More;
use Storable qw( freeze thaw );

BEGIN {
  use_ok 'TUI::Objects::Rect';
  use_ok 'TUI::Objects::StringCollection';
  use_ok 'TUI::Drivers::Const', qw( evBroadcast evNothing );
  use_ok 'TUI::Visuals::ListBox';
}

BEGIN {
  package Local::BroadcastReceiver;
  sub handleEvent {
    my ( $self, $event ) = @_;
    $self->{lastEvent} = {
      what    => $event->{what},
      command => $event->{message}{command},
      infoPtr => $event->{message}{infoPtr},
    };
    $event->{what} = main::evNothing();
    return;
  }
}

my $listBox = new_VListBox( new_TRect( 0, 0, 20, 5 ), 1, undef );
isa_ok( $listBox, VListBox );

my $items = TStringCollection->new( limit => 2, delta => 1 );
$items->atInsert( 0, 'alpha' );
$items->atInsert( 1, 'beta' );
$listBox->newList( $items );
is( $listBox->actualItem, 0, 'newList records its initial focus index' );
is( $listBox->actualField, 'alpha', 'newList records its focused item' );

my $receiver = bless {}, 'Local::BroadcastReceiver';
$listBox->owner( $receiver );
$listBox->setFocusAction( 4321 );
$listBox->focusItem( 1 );
is( $listBox->actualItem, 1, 'focusItem records the focused index' );
is( $listBox->actualField, 'beta', 'focusItem records the item text' );
is( $receiver->{lastEvent}{what}, evBroadcast, 'focus sends a broadcast' );
is( $receiver->{lastEvent}{command}, 4321, 'focus uses the configured action' );
is( ${ $receiver->{lastEvent}{infoPtr} }, 'beta',
  'focus broadcasts a reference to the item text' );

my @record = ('unchanged');
$listBox->getData( \@record );
is_deeply( \@record, ['unchanged'], 'getData preserves the Pascal no-op' );

my $copy = thaw( freeze( $listBox ) );
is( $copy->focusAction, 4321, 'serialized focus action is restored' );
is( $copy->actualItem, 1, 'serialized focus index is restored' );
is( $copy->actualField, 'beta', 'serialized focused item is restored' );

done_testing();
