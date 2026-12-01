#!/usr/bin/perl
#
# PCR duplicate removal with samtools
# own xerces samples, bwa-mem2 BAMs on the xerces-corrected alexis consensus
#
# usage (from own/bwamem2_cons): perl ../../DedupForkOwn.pl *_xercons.bam
#

use Parallel::ForkManager;
my $max = 8;
my $pm = Parallel::ForkManager->new($max);

my $tmp = "/scratch/general/nfs1/u6047808/dedup_own";
system "mkdir -p $tmp\n";

FILES:
foreach $bam (@ARGV){
        $pm->start and next FILES; ## fork
        ## sample names have underscores (1_S1), so match everything before _xercons
        $bam =~ m/^([^\/]+)_xercons\.bam$/ or die "failed to match $bam\n";
        $base = $1."_xercons";
        system "samtools collate -o co_$base.bam $bam $tmp/t$base\n";
        system "samtools fixmate -m co_$base.bam fix_$base.bam\n";
        system "samtools sort -T $tmp/s$base -o sort_$base.bam fix_$base.bam\n";
        ## using default definition of dups
        ## measure positions based on template start/end (default). = -m t
        system "samtools markdup -T $tmp/m$base -r -f dedup_$base.stats.txt sort_$base.bam dedup_$base.bam\n";
        system "samtools index dedup_$base.bam\n";
        system "samtools flagstat dedup_$base.bam > dedup_$base.flagstat.txt\n";
        ## remove intermediates once dedup BAM is indexed
        system "[ -s dedup_$base.bam.bai ] && rm -f co_$base.bam fix_$base.bam sort_$base.bam\n";
        $pm->finish;
}

$pm->wait_all_children;
