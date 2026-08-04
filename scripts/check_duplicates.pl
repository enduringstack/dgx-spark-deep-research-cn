#!/usr/bin/env perl
use strict;
use warnings;
use utf8;
use open qw(:std :encoding(UTF-8));

my $file = shift // 'DGX_SPARK_DEEP_RESEARCH.md';
open my $fh, '<:encoding(UTF-8)', $file or die "cannot read $file: $!\n";
local $/ = '';
my %count;
my %sample;

while (my $paragraph = <$fh>) {
    $paragraph =~ s/^\s+|\s+$//g;
    $paragraph =~ s/\s+/ /g;
    next if length($paragraph) < 200;
    next if $paragraph =~ /^\|/;
    $count{$paragraph}++;
    $sample{$paragraph} //= substr($paragraph, 0, 180);
}

my @duplicates = sort { $count{$b} <=> $count{$a} } grep { $count{$_} > 1 } keys %count;
print "duplicate_long_paragraphs=" . scalar(@duplicates) . "\n";

if (@duplicates) {
    for my $paragraph (@duplicates[0 .. ($#duplicates < 19 ? $#duplicates : 19)]) {
        print "$count{$paragraph}\t$sample{$paragraph}\n";
    }
    exit 2;
}

print "duplicate_gate=pass\n";
