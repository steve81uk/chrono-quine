#!/usr/bin/perl
# Ebb v0 - a language of fading rules.
#   rule line:  still_dark_* still_dark_* => still_dark_W ; w=0.82 ; seen=1797893400 ; half=72h
# Every rule has a strength (w) and a half-life. Strength grows when the rule is right, shrinks when it is wrong,
# and decays with time unless the world keeps proving the rule right. Rules that fade away are forgotten.
# "dream" runs the strongest rules forward to imagine the next few moments.
use strict; use warnings;
my ($seqf, $ebf, $impf, $posf, $logf) = @ARGV;
my $now = $ENV{EBB_NOW} // time;
open my $fh, '<', $seqf or exit 0;
my @h = split ' ', do { local $/; <$fh> };
close $fh;
@h = @h[-1500 .. -1] if @h > 1500;
if (@h < 12) { print "Ebb is waiting for 12 moments (have " . scalar(@h) . ")\n"; exit 0 }
my $MAXK = 3;

sub gmatch {
  my ($p, $g) = @_;
  return 1 if $p eq '*';
  my @p = split /_/, $p; my @g = split /_/, $g;
  for my $i (0 .. $#p) { return 0 unless $p[$i] eq '*' || (defined $g[$i] && $p[$i] eq $g[$i]) }
  return 1;
}
sub pmatch {
  my ($hist, $pat, $end) = @_;
  my $k = @$pat;
  return 0 if $end - $k + 1 < 0;
  for my $i (0 .. $k - 1) { return 0 unless gmatch($pat->[$i], $hist->[$end - $k + 1 + $i]) }
  return 1;
}
sub eff { my $r = shift; return $r->{w} * 0.5 ** (($now - $r->{seen}) / ($r->{half} * 3600)) }
sub key { my $r = shift; return join(' ', @{ $r->{pat} }) . " => $r->{out}" }

my %rules;
if (open my $ef, '<', $ebf) {
  while (<$ef>) {
    chomp; next if /^\s*(#|$)/;
    if (/^(.+?)\s*=>\s*(\S+)\s*;\s*w=([\d.]+)\s*;\s*seen=(\d+)\s*;\s*half=(\d+)h\s*$/) {
      my $r = { pat => [split ' ', $1], out => $2, w => $3, seen => $4, half => $5 };
      $rules{ key($r) } = $r;
    }
  }
  close $ef;
}
my $born = 0;
if (open my $im, '<', $impf) {
  while (<$im>) {
    chomp; next if /^\s*(#|$)/;
    if (/^(.+?)\s*=>\s*(\S+)\s*$/) {
      my $r = { pat => [split ' ', $1], out => $2, w => 0.5, seen => $now, half => 72 };
      unless ($rules{ key($r) }) { $rules{ key($r) } = $r; $born++ }
    }
  }
  close $im;
}

my $pos = 0;
if (open my $pf, '<', $posf) { $pos = <$pf> // 0; chomp $pos; close $pf }
$pos = 0 unless $pos =~ /^\d+$/ && $pos <= @h;
my $from = $pos > $MAXK - 1 ? $pos - 1 : $MAXK - 1;
$from = @h - 200 if @h - $from > 200;
$from = $MAXK - 1 if $from < $MAXK - 1;
for my $t ($from .. $#h - 1) {
  for my $r (values %rules) {
    next unless pmatch(\@h, $r->{pat}, $t);
    if ($h[$t + 1] eq $r->{out}) { $r->{w} += 0.1 * (1 - $r->{w}); $r->{seen} = $now }
    else { $r->{w} *= 0.8 }
  }
}
my $forgot = 0;
for my $k (keys %rules) { if (eff($rules{$k}) < 0.05) { delete $rules{$k}; $forgot++ } }
my @sorted = sort { eff($b) <=> eff($a) || key($a) cmp key($b) } values %rules;
@sorted = @sorted[0 .. 39] if @sorted > 40;

if (open my $wf, '>', $ebf) {
  print $wf "# Ebb rules: strength fades with a half-life unless the world keeps proving them right.\n";
  printf $wf "%s ; w=%.3f ; seen=%d ; half=%dh\n", key($_), $_->{w}, $_->{seen}, $_->{half} for @sorted;
  close $wf;
}
if (open my $pf, '>', $posf) { print $pf scalar(@h), "\n"; close $pf }
if (open my $lf, '>>', $logf) { printf $lf "{\"t\":%d,\"rules\":%d,\"born\":%d,\"forgot\":%d}\n", $now, scalar @sorted, $born, $forgot; close $lf }

sub dream_step {
  my ($hist) = @_;
  my ($best, $conf) = ($hist->[-1], 0);
  for my $r (@sorted) {
    next unless pmatch($hist, $r->{pat}, $#$hist);
    my $e = eff($r);
    ($best, $conf) = ($r->{out}, $e) if $e > $conf;
  }
  return ($best, $conf);
}
my @d = @h[-6 .. -1];
my @path;
my $lowest = 1;
for (1 .. 5) { my ($g, $c) = dream_step(\@d); push @d, $g; push @path, $g; $lowest = $c if $c < $lowest }
printf "Ebb remembers %d habits and forgot %d just now%s\n", scalar @sorted, $forgot, $born ? " (learned $born new)" : "";
printf "Strongest habit: %s (strength %.2f)\n", key($sorted[0]), eff($sorted[0]) if @sorted;
printf "Dream of the next 5 moments: %s\n", join(' -> ', @path);
print "(Steps with no strong habit behind them simply repeat the last moment.)\n" if $lowest == 0;
