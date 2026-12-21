#!/usr/bin/perl
#
# merge overlapping read pairs of the FULL SOAPnuke-cleaned own samples with fastp
# output: <sample>_merged.fq.gz + fastp html/json/log reports, in MapDamage/merged_fastq
# to be followed by alignment 
# usage (from MapDamage/merged_fastq): perl ../MergeFullForkOwn.pl 1_S1 2_S2 ... 8_S8
#

use Parallel::ForkManager;
my $max = 8;
my $pm = Parallel::ForkManager->new($max);

my $clean  = "/uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/own/soapnuke/clean";
my $envbin = "/uufs/chpc.utah.edu/common/home/u6047808/miniforge3/envs/mapdamage/bin";

FILES:
foreach $base (@ARGV){
$pm->start and next FILES; ## fork
$r1 = "$clean/$base/$base"."_1.fq.gz";
$r2 = "$clean/$base/$base"."_2.fq.gz";
## --merge: join overlapping pairs into one read per molecule
## --detect_adapter_for_pe: trim any adapter SOAPnuke missed
## --length_required 30: same minimum length as SOAPnuke
system "$envbin/fastp -i $r1 -I $r2 --merge --merged_out $base"."_merged.fq.gz --detect_adapter_for_pe --length_required 30 -w 4 -j $base"."_fastp.json -h $base"."_fastp.html 2> $base"."_fastp.log\n";
$pm->finish;
}

$pm->wait_all_children;
