#!/usr/bin/perl
#
# bwa-mem2 alignment of own xerces samples (SOAPnuke-cleaned pairs)
# to the xerces-corrected alexis consensus genome
#
# usage (from own/bwamem2_cons): perl ../../BwaMem2ForkOwn.pl ../soapnuke/clean/*/*_1.fq.gz
#

use Parallel::ForkManager;
my $max = 8;
my $pm = Parallel::ForkManager->new($max);

my $bwamem2 = "/uufs/chpc.utah.edu/common/home/u6000989/source/bwa-mem2-2.0pre2_x64-linux/bwa-mem2";
my $genome = "/uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/xerces/vcf/xerces_corrected_alexis.fna";

FILES:
foreach $fq1 (@ARGV){
        $pm->start and next FILES; ## fork
        $fq1 =~ m/([^\/]+)_1\.fq\.gz$/ or die "failed to match $fq1\n";
        $ind = $1;
        ($fq2 = $fq1) =~ s/_1\.fq\.gz$/_2.fq.gz/;
        system "$bwamem2 mem -t 1 -k 19 -r 1.5 -R \'\@RG\\tID:Own-$ind\\tLB:Own-$ind\\tSM:Own-$ind\' $genome $fq1 $fq2 2> ${ind}_xercons.bwa.log | samtools sort -@ 2 -O BAM -o ${ind}_xercons.bam - && samtools index -@ 2 ${ind}_xercons.bam && samtools flagstat ${ind}_xercons.bam > ${ind}_xercons.flagstat.txt\n";
        $pm->finish;
}

$pm->wait_all_children;
