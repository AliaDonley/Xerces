#!/usr/bin/perl
#
# samtools/bcftools variant calling by chromosome
# own xerces samples (bwa-mem2, dedup) on the xerces-corrected alexis consensus
#
# usage (from own/vcf): perl ../../BcfForkOwn.pl chrom*list
#

use Parallel::ForkManager;
my $max = 24;
my $pm = Parallel::ForkManager->new($max);

my $genome = "/uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/xerces/vcf/xerces_corrected_alexis.fna";
my $bams = "bams_own_xercons";

foreach $chrom (@ARGV){
$pm->start and next; ## fork
$chrom =~ /chrom([0-9]+)\.list/ or die "failed here: $chrom\n";
$out = "own_xercons_chrom$1";
system "bcftools mpileup -b $bams -d 1000 -f $genome -R $chrom -a FORMAT/DP,FORMAT/AD -q 20 -Q 30 -I -Ou 2> $out.mpileup.log | bcftools call -v -c -p 0.01 -Oz -o $out.vcf.gz 2> $out.call.log && bcftools index $out.vcf.gz\n";
$pm->finish;
}

$pm->wait_all_children;
