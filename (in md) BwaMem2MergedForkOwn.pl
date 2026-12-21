#!/usr/bin/perl
#
# bwa-mem2 alignment of own xerces samples (fastp-MERGED reads, single-end)
# to the xerces-corrected alexis consensus genome
#
# usage (from MapDamage/merged_bwamem2): perl ../BwaMem2MergedForkOwn.pl ../merged_fastq/*_merged.fq.gz
# for alignment 

use Parallel::ForkManager;
my $max = 8;
my $pm = Parallel::ForkManager->new($max);

my $bwamem2 = "/uufs/chpc.utah.edu/common/home/u6000989/source/bwa-mem2-2.0pre2_x64-linux/bwa-mem2";
my $genome = "/uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/xerces/vcf/xerces_corrected_alexis.fna";

FILES:
foreach $fq (@ARGV){
        $pm->start and next FILES; ## fork
        $fq =~ m/([^\/]+)_merged\.fq\.gz$/ or die "failed to match $fq\n";
        $ind = $1;
        ## merged reads are single-end: one fastq per sample
        system "$bwamem2 mem -t 1 -k 19 -r 1.5 -R \'\@RG\\tID:Own-$ind\\tLB:Own-$ind\\tSM:Own-$ind\' $genome $fq 2> ${ind}_xercons_merged.bwa.log | samtools sort -@ 2 -O BAM -o ${ind}_xercons_merged.bam - && samtools index -@ 2 ${ind}_xercons_merged.bam && samtools flagstat ${ind}_xercons_merged.bam > ${ind}_xercons_merged.flagstat.txt\n";
        $pm->finish;
}

$pm->wait_all_children;
