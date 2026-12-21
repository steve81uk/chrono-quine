#!/usr/bin/perl
# Perl: names repeated glyph sequences with coined words (deterministic per sequence).
use strict; use warnings;
my ($seqf, $outf) = @ARGV;
open my $fh, '<', $seqf or exit 0;
my @g = split ' ', do { local $/; <$fh> };
close $fh;
exit 0 if @g < 10;
@g = @g[-2000 .. -1] if @g > 2000;
my %c;
for my $n (2 .. 3) { for my $i (0 .. $#g - $n + 1) { $c{ join '>', @g[$i .. $i + $n - 1] }++ } }
my @syl = qw(ka lo mi ne ru sha ta vo zen ith ora quel);
my %used;
sub coin {
  my $h = 5381;
  $h = ($h * 33 + ord) % 4294967296 for split //, shift;
  my $w = '';
  for (1 .. 2 + $h % 2) { $w .= $syl[$h % @syl]; $h = int($h / @syl) + 7 }
  $w .= $syl[$h % @syl] while $used{$w}++;
  return ucfirst $w;
}
my @keys = sort { $c{$b} <=> $c{$a} || $a cmp $b } grep { $c{$_} >= 3 } keys %c;
@keys = @keys[0 .. 39] if @keys > 40;
open my $out, '>', $outf or exit 0;
for my $k (@keys) { printf $out "%s\t%d\t%s\n", coin($k), $c{$k}, $k }
close $out;
printf "%s x%d = %s\n", (split /\t/)[0, 1, 2] for map { my $l = $_; chomp(my $x = `sed -n ${l}p \Q$outf\E`); $x } 1 .. (@keys < 5 ? scalar @keys : 5);
