package TUI::Visuals;
# ABSTRACT: Visual components for TUI::Vision

use 5.010;
use strict;
use warnings;

our $VERSION = '2.000003';
$VERSION =~ tr/_//d;
our $AUTHORITY = 'cpan:BRICKPOOL';

use Import::Into;

use TUI::Visuals::Button;
use TUI::Visuals::Const;
use TUI::Visuals::ComboBox;
use TUI::Visuals::TextBox;
use TUI::Visuals::FileDialog;
use TUI::Visuals::FileInputLine;
use TUI::Visuals::FileSelect;
use TUI::Visuals::InputLine;
use TUI::Visuals::ListBox;
use TUI::Visuals::ScrollList;
use TUI::Visuals::InfoDialog;
use TUI::Visuals::Utils;

sub import {
  my $target = caller;
  TUI::Visuals::Const->import::into( $target, qw( :all ) );
  TUI::Visuals::ComboBox->import::into( $target );
  TUI::Visuals::Button->import::into( $target );
  TUI::Visuals::TextBox->import::into( $target );
  TUI::Visuals::FileDialog->import::into( $target );
  TUI::Visuals::FileInputLine->import::into( $target );
  TUI::Visuals::FileSelect->import::into( $target );
  TUI::Visuals::InputLine->import::into( $target );
  TUI::Visuals::ListBox->import::into( $target );
  TUI::Visuals::ScrollList->import::into( $target );
  TUI::Visuals::InfoDialog->import::into( $target );
  TUI::Visuals::Utils->import::into( $target, qw( :all ) );
}

sub unimport {
  my $caller = caller;
  TUI::Visuals::Const->unimport::out_of( $caller );
  TUI::Visuals::ComboBox->unimport::out_of( $caller );
  TUI::Visuals::Button->unimport::out_of( $caller );
  TUI::Visuals::TextBox->unimport::out_of( $caller );
  TUI::Visuals::FileDialog->unimport::out_of( $caller );
  TUI::Visuals::FileInputLine->unimport::out_of( $caller );
  TUI::Visuals::FileSelect->unimport::out_of( $caller );
  TUI::Visuals::InputLine->unimport::out_of( $caller );
  TUI::Visuals::ListBox->unimport::out_of( $caller );
  TUI::Visuals::ScrollList->unimport::out_of( $caller );
  TUI::Visuals::InfoDialog->unimport::out_of( $caller );
  TUI::Visuals::Utils->unimport::out_of( $caller );
}

1;
