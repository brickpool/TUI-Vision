use strict;
use warnings;

use File::Temp qw(tempfile);
use Test::More;
use TUI::FormBuilder::Context;

my $source = <<'FRM';
Version 1.00
BEGIN Form frmAbout
    Caption = "About"
    BackColor = QBColor(1)
    BEGIN CommandButton cmdOK
        Caption = "&OK"
        Tag = "unused"
    END
END
FRM

subtest 'load_file parses the form without returning a target' => sub {
  my ( $fh, $filename ) = tempfile( UNLINK => 1 );
  print {$fh} $source or die "Cannot write $filename: $!";
  close $fh or die "Cannot close $filename: $!";

  my $context = TUI::FormBuilder::Context->new;
  my $result = $context->load_file( $filename );
  ok( !defined $result, 'load_file returns no target object' );

  is_deeply(
    [ sort map {
      $_->{object}->name . '.' . $_->{property}->name
    } $context->unconsumed_properties ],
    [ 'cmdOK.Caption', 'cmdOK.Tag', 'frmAbout.BackColor',
      'frmAbout.Caption' ],
    'retains parsed properties from the root and its child',
  );
};

subtest 'load_string replaces the parsed root without returning a target' => sub {
  my $context = TUI::FormBuilder::Context->new;
  my $result = $context->load_string( $source );
  ok( !defined $result, 'load_string returns no target object' );

  my @properties = $context->unconsumed_properties;
  my ($caption) = grep {
    $_->{object}->name eq 'frmAbout'
      && $_->{property}->name eq 'Caption'
  } @properties;
  is( $caption->{property}->consume, 'About',
    'parsed property values remain available to consume' );

  my $replacement = $source;
  $replacement =~ s/frmAbout/frmNext/;
  $context->load_string( $replacement );
  is_deeply(
    [ sort map {
      $_->{object}->name . '.' . $_->{property}->name
    } $context->unconsumed_properties ],
    [ 'cmdOK.Caption', 'cmdOK.Tag', 'frmNext.BackColor',
      'frmNext.Caption' ],
    'a subsequent load installs a fresh, unconsumed tree',
  );
};

subtest 'parse errors are explicit and do not replace the current tree' => sub {
  my $context = TUI::FormBuilder::Context->new;
  $context->load_string( $source );

  my $invalid = <<'FRM';
Version 1.00
BEGIN Form frmBroken
    Caption "Missing equals"
END
FRM
  my $ok = eval { $context->load_string( $invalid ); 1 };
  my $error = $@;
  ok( !$ok, 'rejects malformed form input' );
  like( $error, qr/on line \d+ at:/, 'preserves the parser error' );

  is_deeply(
    [ sort map {
      $_->{object}->name . '.' . $_->{property}->name
    } $context->unconsumed_properties ],
    [ 'cmdOK.Caption', 'cmdOK.Tag', 'frmAbout.BackColor',
      'frmAbout.Caption' ],
    'keeps the previous parsed tree after a parse error',
  );
};

done_testing();
