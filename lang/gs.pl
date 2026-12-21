#!/usr/bin/perl
# glyphscript v1 - a tiny rule language the system writes and tests itself.
#   rule:  still_dark_* still_dark_* => still_dark_W
#   meaning: if the last glyphs match the pattern (fields may be * wildcards), predict the next glyph.
# This script is the interpreter AND the evolver. It only reads state data and writes lang/rules.gs and its log.
use strict; use warnings;
my ($seqf, $rulef, $logf) = @ARGV;
open my $fh, '<', $seqf or exit 0;
my @h = split ' ', do { local $/; <$fh> };
close $fh;
@h = @h[-1500 .. -1] if @h > 1500;
if (@h < 30) { print "glyphscript: waiting for 30 glyphs (have " . scalar(@h) . ")\n"; exit 0 }
my $MAXK = 3;

my @rules;
if (open my $rf, '<', $rulef) {
  while (<$rf>) { chomp; next if /^\s*(#|$)/; push @rules, { pat => [split ' ', $1], out => $2 } if /^(.+?)\s*=>\s*(\S+)\s*$/ }
  close $rf;
}

sub gmatch {
  my ($p, $g) = @_;
  return 1 if $p eq '*';
  my @p = split /_/, $p; my @g = split /_/, $g;
  for my $i (0 .. $#p) { return 0 unless $p[$i] eq '*' || (defined $g[$i] && $p[$i] eq $g[$i]) }
  return 1;
}
sub pmatch {
  my ($pat, $end) = @_;
  my $k = @$pat;
  return 0 if $end - $k + 1 < 0;
  for my $i (0 .. $k - 1) { return 0 unless gmatch($pat->[$i], $h[$end - $k + 1 + $i]) }
  return 1;
}
sub spec { my $s = 0; for my $t (@{ $_[0] }) { $s += grep { $_ ne '*' } split /_/, $t } return $s }
sub predict {
  my ($rs, $end) = @_;
  my %v;
  for my $r (@$rs) { $v{ $r->{out} } += spec($r->{pat}) if pmatch($r->{pat}, $end) }
  my ($best) = sort { $v{$b} <=> $v{$a} || $a cmp $b } keys %v;
  return defined $best ? $best : $h[$end];   # default rule: persistence (repeat the last glyph)
}
sub accuracy {
  my $rs = shift;
  my ($hit, $tot) = (0, 0);
  my $from = @h > 301 ? @h - 301 : $MAXK;
  for my $t ($from .. $#h - 1) { $tot++; my $p = predict($rs, $t); $hit++ if defined $p && $p eq $h[$t + 1] }
  return $tot ? $hit / $tot : 0;
}
sub baseline {
  my ($hit, $tot) = (0, 0);
  my $from = @h > 301 ? @h - 301 : $MAXK;
  for my $t ($from .. $#h - 1) { $tot++; $hit++ if $h[$t] eq $h[$t + 1] }
  return $tot ? $hit / $tot : 0;
}
sub rscore {
  my $r = shift;
  my ($f, $hit) = (0, 0);
  for my $t ($MAXK - 1 .. $#h - 1) { if (pmatch($r->{pat}, $t)) { $f++; $hit++ if $h[$t + 1] eq $r->{out} } }
  $r->{f} = $f; $r->{p} = $f ? $hit / $f : 0;
  return $f >= 3 ? $r->{p} * log(1 + $f) : 0;
}

my @log;
if (open my $lf, '<', $logf) { @log = <$lf>; close $lf }
my $gen = @log;
my ($lastlen) = (@log ? $log[-1] =~ /"len":(\d+)/ : (0));
$lastlen //= 0;
my $today = sprintf "%04d-%02d-%02d", (gmtime)[5] + 1900, (gmtime)[4] + 1, (gmtime)[3];
my $todays = grep { /"d":"$today"/ } @log;

if ($gen > 0 && (@h - $lastlen < 5 || $todays >= 6)) {
  my $p = predict(\@rules, $#h);
  printf "glyphscript: resting at generation %d (%d rules)%s\n", $gen, scalar @rules, defined $p ? "; next glyph likely $p" : "";
  exit 0;
}

# conception: propose rules from observed contexts, then mutate by wildcarding one field per glyph
my %ctx;
for my $k (1 .. $MAXK) { for my $t ($k - 1 .. $#h - 1) { $ctx{ join ' ', @h[$t - $k + 1 .. $t] }{ $h[$t + 1] }++ } }
my %pool;
$pool{ join(' ', @{ $_->{pat} }) . " => $_->{out}" } = $_ for @rules;
for my $c (keys %ctx) {
  my ($best) = sort { $ctx{$c}{$b} <=> $ctx{$c}{$a} || $a cmp $b } keys %{ $ctx{$c} };
  next if $ctx{$c}{$best} < 3;
  next if $best eq (split ' ', $c)[-1];   # persistence is the default; only learn rules that predict a change
  $pool{"$c => $best"} //= { pat => [split ' ', $c], out => $best };
  for (1 .. 2) {
    my @p = map { my @f = split /_/; $f[int rand @f] = '*'; join '_', @f } split ' ', $c;
    $pool{ join(' ', @p) . " => $best" } //= { pat => \@p, out => $best };
  }
}
# selection: keep the best-scoring rules, accept the new set only if it predicts at least as well
my @new = grep { $_->{p} >= 0.35 } sort { rscore($b) <=> rscore($a) || join(' ', @{ $a->{pat} }) cmp join(' ', @{ $b->{pat} }) } values %pool;
@new = @new[0 .. 23] if @new > 24;
my ($acc_old, $acc_new, $base) = (accuracy(\@rules), accuracy(\@new), baseline());
my $kept = ($acc_new >= $acc_old) ? 1 : 0;
my @use = $kept ? @new : @rules;
$gen++;
if ($kept && open my $wf, '>', $rulef) {
  printf $wf "# glyphscript rules - generation %d, accuracy %.0f%% (repeat-last baseline %.0f%%)\n", $gen, 100 * $acc_new, 100 * $base;
  print $wf join(' ', @{ $_->{pat} }) . " => $_->{out}\n" for @use;
  close $wf;
}
if (open my $lf, '>>', $logf) {
  printf $lf "{\"t\":%d,\"d\":\"%s\",\"len\":%d,\"gen\":%d,\"acc\":%.3f,\"base\":%.3f,\"rules\":%d,\"kept\":%d}\n", time, $today, scalar @h, $gen, $acc_new, $base, scalar @use, $kept;
  close $lf;
}
my $p = predict(\@use, $#h);
printf "gen %d: accuracy %.0f%% vs repeat-last %.0f%%, %d rules%s\n", $gen, 100 * ($kept ? $acc_new : $acc_old), 100 * $base, scalar @use, $kept ? "" : " (new set rejected)";
printf "best rule: %s => %s\n", join(' ', @{ $use[0]{pat} }), $use[0]{out} if @use;
printf "next glyph likely: %s\n", $p if defined $p;
