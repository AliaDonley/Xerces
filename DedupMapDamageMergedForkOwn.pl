#!/usr/bin/perl
#
# dedup merged-read bwa-mem2 BAMs (single-end), keep MAPQ >= 20 primary reads,
# then mapDamage: plots + lgdistribution + Bayesian stats (1M-read downsample),
# then --rescale-only on all reads
#
# usage (from MapDamage/merged_bwamem2): perl ../DedupMapDamageMergedForkOwn.pl *_xercons_merged.bam
#

use Parallel::ForkManager;
my $max = 8;
my $pm = Parallel::ForkManager->new($max);

my $genome = "/uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/xerces/vcf/xerces_corrected_alexis.fna";
my $envbin = "/uufs/chpc.utah.edu/common/home/u6047808/miniforge3/envs/mapdamage/bin";
my $mdout  = "/uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/MapDamage/mapdamage_full_mem2";
my $tmp    = "/scratch/general/nfs1/u6047808/dedup_merged";
system "mkdir -p $tmp $mdout\n";

FILES:
foreach $bam (@ARGV){
        $pm->start and next FILES; ## fork
        $bam =~ m/^([^\/]+)_xercons_merged\.bam$/ or die "failed to match $bam\n";
        $ind = $1;
        ## single-end dedup (merged reads)
        system "samtools markdup -T $tmp/m$ind -r -f dedup_${ind}_xercons_merged.stats.txt $bam dedup_${ind}_xercons_merged.bam && samtools index dedup_${ind}_xercons_merged.bam && samtools flagstat dedup_${ind}_xercons_merged.bam > dedup_${ind}_xercons_merged.flagstat.txt\n";
        ## MAPQ >= 20 primary reads for mapDamage
        system "samtools view -b -F 0x904 -q 20 -o q20_${ind}_xercons_merged.bam dedup_${ind}_xercons_merged.bam && samtools index q20_${ind}_xercons_merged.bam\n";
        ## plots + lgdistribution + MCMC stats on a 1M-read random subset
        system "PATH=$envbin:\$PATH mapDamage -i q20_${ind}_xercons_merged.bam -r $genome -d $mdout/$ind --downsample=1000000 --merge-reference-sequences\n";
        ## rescaled BAM from ALL reads, using the stats just estimated
        system "PATH=$envbin:\$PATH mapDamage -i q20_${ind}_xercons_merged.bam -r $genome -d $mdout/$ind --rescale-only --merge-reference-sequences\n";
        $pm->finish;
}

$pm->wait_all_children;
