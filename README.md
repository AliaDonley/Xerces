Xerces samples 1-8 (4 xerces phenotypes, 4 antiacis phenotypes) extracted with NEB kit, lib prepped with IDT 16rxn ssnda kit. 

My 8 samples have been aligned, filtered for pcr duplicates, and variant called against a xerces corrected G. alexis reference, giving 2,240,565 filtered snps across 7 samples (leaving out poor quality sample 4). Reference was built from 14 published xerces samples from NCBI. All 8 of my samples are low coverage (.4-6.1x) and show obvious aDNA damage. Want to decide on:

- actually dropping sample 4 given its really low coverage - do a quality a check on all. if quality is fine, keep in for variant calling. fragment size distributions. alignment rates 
-     bwamem sam c and sam p in parallelpaired end or single end. run aln. sa (sa and pe. do pe). set number of mismatches you're allowing. total to 4 or 5. number in seed 20bp and 2 in seed. will drop alignment rate. what does fragment size distribution look like. with aln and sam p. do mapdamage on bwamem2 and bwaaln samp. run countsoftclip on .sam files on bwamem and aln samp files to check soft clipping numbers. 
- setting genotypes with fewer than 2 reads to missing (so as to remove noise)
- obviously removing c to t and g to a snps to get rid of damage
- Add a site maximum depth and a site minimum depth? (removing dupllicated regions or repeats and sites w/ too few reads)
- use hard genotupes or gentoype liklihoods downstream givin the depths (fact vs most likely)

/uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces

# RAW DATA
G. alexis genome downloaded from NCBI using [01_get_reference.sh](01_get_reference.sh)
```sh
#!/bin/sh
#SBATCH --time=24:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=4
#SBATCH --account=gompert-np
#SBATCH --partition=gompert-np
#SBATCH --job-name=get_reference
#SBATCH --mail-type=FAIL
#SBATCH --mail-user=alia.donley@usu.edu


module load bwa
module load samtools

cd /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/ReferenceGenome

wget -nc https://ftp.ncbi.nlm.nih.gov/genomes/all/GCA/905/404/095/GCA_905404095.1_ilGlaAlex1.1/GCA_905404095.1_ilGlaAlex1.1_genomic.fna.gz
gunzip -k GCA_905404095.1_ilGlaAlex1.1_genomic.fna.gz

bwa index GCA_905404095.1_ilGlaAlex1.1_genomic.fna
samtools faidx GCA_905404095.1_ilGlaAlex1.1_genomic.fna
```
Lygdamus and Xerces data obtained using [03_download_lygdamus.sh](03_download_lygdamus.sh) and [03_download_xerces.sh](03_download_xerces.sh). Lyg will be shown below. All prep steps for this download are detailed in the file above labelled [02_inbetween_downloads.bash](02_inbetween_downloads.bash)
```sh
#!/bin/sh
#SBATCH --time=24:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --account=gompert-np
#SBATCH --partition=gompert-np
#SBATCH --job-name=dl_lygdamus
#SBATCH --mail-type=FAIL
#SBATCH --mail-user=alia.donley@usu.edu


cd /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces
wget -nc -i lygdamus_fastq_urls.txt
```

Need to now trim off all the extra junk from xerces and lygdamus files. First going to recreate the accession .txt files, install a package, and then run a forked .pl script

Already have adna trim and adapterremoval installed, using this to activate it

conda activate adna_trim
conda install -c bioconda -c conda-forge perl-parallel-forkmanager -y
perl -MParallel::ForkManager -e 'print "OK\n"'
conda deactivate 


# Making the accession .txt files
wget -O ena_report.tsv "https://www.ebi.ac.uk/ena/portal/api/filereport?accession=PRJEB47122&result=read_run&fields=run_accession,scientific_name,fastq_ftp&format=tsv"
awk -F'\t' '$2=="Glaucopsyche lygdamus" && $3!=""' ena_report.tsv > lygdamus_runs.tsv
awk -F'\t' '$2=="Glaucopsyche lygdamus xerces" && $3!=""' ena_report.tsv > xerces_runs.tsv
cut -f1 lygdamus_runs.tsv > lygdamus_accessions.txt
cut -f1 xerces_runs.tsv   > xerces_accessions.txt
cut -f3 lygdamus_runs.tsv | tr ';' '\n' | sed 's|^|ftp://|' > lygdamus_fastq_urls.txt
cut -f3 xerces_runs.tsv   | tr ';' '\n' | sed 's|^|ftp://|' > xerces_fastq_urls.txt

Also cut one lygdamus out, this is the corrected file:
grep -v "ERR13648410" lygdamus_accessions.txt > lygdamus_accessions_tmp.txt
mv lygdamus_accessions_tmp.txt lygdamus_accessions.txt

Lyg should have 22 and xerces should have 16

Then trimmed with 04_trim_lyg.sh and 04_trim_xerces.sh (both are up above)
[04_trim_xerces.sh](04_trim_xerces.sh)
```sh
#!/bin/sh
#SBATCH --time=24:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=15
#SBATCH --account=gompert-np
#SBATCH --partition=gompert-np
#SBATCH --job-name=trim_xerces
#SBATCH --mail-type=FAIL
#SBATCH --mail-user=alia.donley@usu.edu

source ~/miniforge3/bin/activate adna_trim

cd /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/xerces
perl xerFork.pl $(cat ../xerces_accessions.txt)
```
which ran: [xerFork.pl](xerFork.pl)
```pl
#!/usr/bin/perl
use Parallel::ForkManager;
my $max = 15;
my $pm = Parallel::ForkManager->new($max);

FILES:
foreach $ind (@ARGV){
    $pm->start and next FILES;
    my $fq1 = "raw/${ind}_1.fastq.gz";
    my $fq2 = "raw/${ind}_2.fastq.gz";
    system "adapterremoval --in-file1 $fq1 --in-file2 $fq2 --out-prefix trimmed/$ind --merge --min-length 25 --threads 1\n";
    $pm->finish;
}
$pm->wait_all_children;
```
and [lygFork.pl](lygFork.pl)
```pl
#!/usr/bin/perl
use Parallel::ForkManager;
my $max = 15;
my $pm = Parallel::ForkManager->new($max);

FILES:
foreach $ind (@ARGV){
    $pm->start and next FILES;
    my $fq1 = "raw/${ind}_1.fastq.gz";
    my $fq2 = "raw/${ind}_2.fastq.gz";
    system "fastp -i $fq1 -I $fq2 -o trimmed/${ind}_1.trim.fastq.gz -O trimmed/${ind}_2.trim.fastq.gz -j trimmed/${ind}.json -h trimmed/${ind}.html\n";
    $pm->finish;
}
$pm->wait_all_children;
```



Retried cleaning with Soapnuke like last time. Submitted [Soapnuke.sh](Soapnuke.sh) (has all lyg, xer, and my own):
```
#!/bin/sh
#SBATCH --time=240:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=30
#SBATCH --account=gompert-kp
#SBATCH --partition=gompert-kp
#SBATCH --job-name=soapnuke
#SBATCH --mail-type=FAIL
#SBATCH --mail-user=alia.donley@usu.edu


ml gcc
cd /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces
perl nukeForkLyg.pl lygdamus/raw/*_1.fastq.gz
#perl nukeForkXer.pl xerces/raw/*_1.fastq.gz
#perl nukeForkOwn.pl /uufs/chpc.utah.edu/common/home/u6047808/Xerces/genome/[1-8]_S*_R1_001.fastq.gz

```
which ran [nukeForkXer.pl](nukeForkXer.pl):
```sh
#!/usr/bin/perl
#
#soapnuke alignment 
#doing before alignment with bwamem2


use Parallel::ForkManager;
my $max = 15;
my $pm = Parallel::ForkManager->new($max);
my $outroot = "/uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/xerces/soapnuke/clean";
my $minlen = 30;

FILES:
foreach $fq1 (@ARGV){
        $pm->start and next FILES; ## fork
        ($fq2 = $fq1) =~ s/_1\.fastq\.gz$/_2.fastq.gz/ or die "failed substitution for $fq1\n";
        $fq1 =~ m/^(.*\/)?(xerces)\/raw\/([^\/]+)_1\.fastq\.gz$/ or die "failed to match $fq1\n";
        $id = $1;
        $outdir = "$outroot/$id";
        system "mkdir -p $outdir\n";
        system "~/SOAPnuke/SOAPnuke filter -n 0.05 -l 20 -q 0.3 --ada_trim --polyX 50 --minReadLen $minlen -1 $fq1 -2 $fq2 -C ${id}_1.fq.gz -D ${id}_2.fq.gz -o $outdir\n";
        $pm->finish;
}
$pm->wait_all_children;
```
Also have [nukeForkLyg.pl](nukeForkLyg.pl) and [nukeForkOwn.pl](nukeForkOwn.pl)

## Alignment of my own samples will depend on which alignment worked better. I'm running bwamem2 and bwa aln. bwamem2 uses softclipping and I want to be sure the alignment rates are not vastly different. 

# Alignment with bwa aln
## Aligning lygdamus to alexis genome to make a corrected reference. Contains contemporary samples and ..2? museum samples
Ran [05_align_lygdamus_bwaaln.sh](05_align_lygdamus_bwaaln.sh)
```sh
#!/bin/bash
#SBATCH --time=240:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=30
#SBATCH --cpus-per-task=8
#SBATCH --mem=80G
#SBATCH --account=usubio-kp
#SBATCH --partition=usubio-kp
#SBATCH --job-name=align_lyg_bwaaln
#SBATCH --mail-type=FAIL
#SBATCH --mail-user=alia.donley@usu.edu
#SBATCH -o /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/logs/align_lyg_bwaaln%A_%a.out

module load bwa
module load samtools
##Version: 1.16 (using htslib 1.16)

cd /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces
mkdir -p lygdamus/bwaaln

perl BwaAlnFork.pl lygdamus/soapnuke/clean/*/*_1.fq.gz
```
Which runs [BwaAlnForkLyg.pl](BwaAlnForkLyg.pl)
```
#!/usr/bin/perl
#
# alignment with bwa aln + sampe (SOAPnuke-cleaned pairs)
#

use Parallel::ForkManager;
my $max = 8;
my $pm = Parallel::ForkManager->new($max);
my $base = "/uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces";
## fix me my $genome = "$base/ReferenceGenome/GCA_905404095.1_ilGlaAlex1.1_genomic.fna";
my $tmp = "$base/lygdamus/aln_tmp";

FILES:
foreach $fq1 (@ARGV){
        $pm->start and next FILES; ## fork
        $fq2 = $fq1;
        $fq2 =~ s/_1\.fq\.gz/_2.fq.gz/ or die "failed substitution for $fq1\n";
        $fq1 =~ m/clean\/([A-Za-z0-9]+)/ or die "failed to match id $fq1\n";
        $ind = $1;
        $out = "$base/lygdamus/bam/$ind.alexis_bwaaln_soapnuke.sorted.bam";
        system "bwa aln -t 2 $genome $fq1 > $tmp/$ind.1.sai && bwa aln -t 2 $genome $fq2 > $tmp/$ind.2.sai && bwa sampe -r \'\@RG\\tID:LygAln-"."$ind\\tLB:LygAln-"."$ind\\tSM:LygAln-"."$ind"."\' $genome $tmp/$ind.1.sai $tmp/$ind.2.sai $fq1 $fq2 | samtools sort -@ 2 -m 1G -O BAM -o $out - && samtools index -@ 2 $out && rm -f $tmp/$ind.1.sai $tmp/$ind.2.sai\n";

        $pm->finish;
}

$pm->wait_all_children;
```

## Aligning xerces to alexis genome to make a corrected reference
Ran [05_align_xerces_bwaaln.sh](05_align_xerces_bwaaln.sh)
```#!/bin/bash
#SBATCH --time=240:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=20
#SBATCH --mem=80G
#SBATCH --account=usubio-kp
#SBATCH --partition=usubio-kp
#SBATCH --exclude=kp293
#SBATCH --job-name=align_xer_bwaaln
#SBATCH --mail-type=FAIL
#SBATCH --mail-user=alia.donley@usu.edu
#SBATCH -o /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/logs/align_xer_bwaaln_%j.out

module load bwa
module load samtools
##Version: 1.16 (using htslib 1.16)

cd /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces
mkdir -p xerces/bwaaln

perl BwaAlnForkXer.pl xerces/soapnuke/clean/*/*_1.fq.gz
```
Which Ran [BwaAlnForkXer.pl](BwaAlnForkXer.pl)
```
#!/usr/bin/perl
#
# alignment with bwa aln + sampe (SOAPnuke-cleaned xerces pairs, aDNA settings)
#Alignment of musuem xerces on ncbi

use Parallel::ForkManager;
my $max = 7;
my $pm = Parallel::ForkManager->new($max);
my $base = "/uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces";
my $genome = "$base/ReferenceGenome/GCA_905404095.1_ilGlaAlex1.1_genomic.fna";
my $tmp = "$base/xerces/aln_tmp";

FILES:
foreach $fq1 (@ARGV){
        $pm->start and next FILES; ## fork
        $fq2 = $fq1;
        $fq2 =~ s/_1\.fq\.gz/_2.fq.gz/ or die "failed substitution for $fq1\n";
        $fq1 =~ m/clean\/([A-Za-z0-9]+)/ or die "failed to match id $fq1\n";
        $ind = $1;
        $out = "$base/xerces/bam/$ind.alexis_bwaaln_soapnuke.sorted.bam";
        system "bwa aln -l 1024 -n 0.01 -o 2 -t 2 $genome $fq1 > $tmp/$ind.1.sai && bwa aln -l 1024 -n 0.01 -o 2 -t 2 $genome $fq2 > $tmp/$ind.2.sai && bwa sampe -r \'\@RG\\tID:XerAln-"."$ind\\tLB:XerAln-"."$ind\\tSM:XerAln-"."$ind"."\' $genome $tmp/$ind.1.sai $tmp/$ind.2.sai $fq1 $fq2 | samtools sort -@ 2 -m 1G -O BAM -o $out - && samtools index -@ 2 $out && rm -f $tmp/$ind.1.sai $tmp/$ind.2.sai\n";

        $pm->finish;
}

$pm->wait_all_children;
```
# Using bwa-mem2 
## aligning lygdamus to alexis
Ran [05_align_lygdamus_bwamem2.sh](05_align_lygdamus_bwamem2.sh) 
```
#!/bin/bash
#SBATCH --time=240:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=16
#SBATCH --mem=340G
#SBATCH --account=gompert-np
#SBATCH --partition=gompert-np
#SBATCH --job-name=bwamem_lyg
#SBATCH --mail-type=FAIL
#SBATCH --mail-user=alia.donley@usu.edu


ml samtools

cd /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces
perl BwaMemForkLyg.pl lygdamus/soapnuke/clean/*/*_1.fq.gz
```
Which ran [BwaMemForkLyg.pl](BwaMemForkLyg.pl)
```
#!/usr/bin/perl
#
#


use Parallel::ForkManager;
my $max = 7;
my $pm = Parallel::ForkManager->new($max);
my $base = "/uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces";
my $genome = "/uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/ReferenceGenome/alexis_bwamem2/GCA_905404095.1_ilGlaAlex1.1_genomic.fna";
my $bwa2 = "/uufs/chpc.utah.edu/common/home/u6000989/source/bwa-mem2-2.0pre2_x64-linux/bwa-mem2";

FILES:
foreach $fq1 (@ARGV){
        $pm->start and next FILES; ## fork
        $fq2 = $fq1;
        $fq2 =~ s/_1\.fq\.gz$/_2.fq.gz/ or die "failed substitution for $fq1\n";
        $fq1 =~ m/clean\/([^\/]+)\/\1_1\.fq\.gz$/ or die "failed to match id $fq1\n";
        $ind = $1;
        $out = "$base/lygdamus/bwamem2/$ind.alexis_bwamem2_soapnuke.sorted.bam";
        system "$bwa2 mem -t 2 -k 19 -r 1.5 -R \'\@RG\\tID:LygMem2-"."$ind\\tLB:LygMem2-"."$ind\\tSM:LygMem2-"."$ind"."\' $genome $fq1 $fq2 | samtools sort -@ 2 -m 1G -O BAM -o $out - && samtools index -@ 2 $out\n";
        $pm->finish;
}

$pm->wait_all_children;
```

## Did the same for xerces. In all, ran bwamem2 for both lyg and xer, and bwa aln for lyg and xer, aligning both to alexis. 


## Decided to use the xerces set aligned to alexis using bwamem2.

# Need to duplicate first using dedup. 
Input is the 14 published xerces samples (ENA blah blah). Reads have been cleaned with Soapnuke (min 30bp). 

Submit [05.5_dedup_xer.sh](05.5_dedup_xer.sh)
```
#!/bin/sh
#SBATCH --time=72:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=14
#SBATCH --mem=96G
#SBATCH --account=gompert-np
#SBATCH --partition=gompert-np
#SBATCH --job-name=dedup_xer
#SBATCH --mail-type=FAIL,END
#SBATCH --mail-user=alia.donley@usu.edu


module load samtools
## version 1.16

cd /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/xerces/bwamem2

perl /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/dedup_xer.pl ERR*_ERR*.bam
```
Which ran [dedup_xer.pl](dedup_xer.pl)
```

#!/usr/bin/perl
#
# PCR duplicate removal with samtools
# xerces (ENA) bwa-mem2 BAMs on G. alexis
#
# usage (from xerces/bwamem2): perl ../../DedupForkXer.pl ERR*_ERR*.bam
#

use Parallel::ForkManager;
my $max = 14;
my $pm = Parallel::ForkManager->new($max);

my $tmp = "/scratch/general/nfs1/u6047808/dedup_xer";
system "mkdir -p $tmp\n";

FILES:
foreach $bam (@ARGV){
        $pm->start and next FILES; ## fork
        $bam =~ m/^([A-Za-z0-9]+)/ or die "failed to match $bam\n";
        $base = $1;
        system "samtools collate -o co_$base.bam $bam $tmp/t$base\n";
        system "samtools fixmate -m co_$base.bam fix_$base.bam\n";
        system "samtools sort -T $tmp/s$base -o sort_$base.bam fix_$base.bam\n";
        ## using default definition of dups
        ## measure positions based on template start/end (default). = -m t
        system "samtools markdup -T $tmp/m$base -r -f dedup_$base.stats.txt sort_$base.bam dedup_$base.bam\n";
        system "samtools index dedup_$base.bam\n";
        system "samtools flagstat dedup_$base.bam > dedup_$base.flagstat.txt\n";
        ## remove intermediates once dedup BAM exists
        system "[ -s dedup_$base.bam.bai ] && rm -f co_$base.bam fix_$base.bam sort_$base.bam\n";
        $pm->finish;
}

$pm->wait_all_children;
```
output xerces/bwamem2/dedup_ERR*.bam
## after filtering with dedup,  Variant calling using bcf tools
Submitted [06_VariantCall_BCF.sh](06_VariantCall_BCF.sh)
```sh
#!/bin/sh
#SBATCH --time=240:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=24
#SBATCH --account=gompert-np
#SBATCH --partition=gompert-np
#SBATCH --job-name=bcf_call
#SBATCH --mail-type=FAIL
#SBATCH --mail-user=alia.donley@usu.edu


module load samtools
## version 1.16
module load bcftools
## version 1.16

cd /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/xerces/vcf
perl /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/BcfForkXer.pl chrom*list 


 variant call the bams, to vcf, and then use bcfconsensus (takes original genome and those vcfs)
```
Which ran [BcfForkXer.pl](BcfForkXer.pl):
```pl
#!/usr/bin/perl
#
# samtools/bcftools variant calling by chromosome, xerces (ENA) on G. alexis
#

use Parallel::ForkManager;
my $max = 24;
my $pm = Parallel::ForkManager->new($max);
my $genome = "/uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/ReferenceGenome/GCA_905404095.1_ilGlaAlex1.1_genomic.fna";

FILES:
foreach $chrom (@ARGV){
        $pm->start and next; ## fork
        $chrom =~ /chrom([0-9]+)\.list/ or die "failed here: $chrom\n";
        $out = "xer_alexis_chrom$1";
        system "bcftools mpileup -b bams_xerces_alexis -d 1000 -f $genome -R $chrom -a FORMAT/DP,FORMAT/AD -q 20 -Q 30 -I -Ou | bcftools call -v -c -p 0.01 -Ov -o $out.vcf 2> $out.log\n";
        $pm->finish;
}

$pm->wait_all_children;
```
output:24 vcfs, compressed with bgzip and indexed 

# Making Corrected Reference Genome (consensus)
Indexes new reference
[07_consensus.sh](07_consensus.sh)
```sh
#!/bin/sh
#SBATCH --time=24:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=4
#SBATCH --mem=32G
#SBATCH --account=gompert-np
#SBATCH --partition=gompert-np
#SBATCH --job-name=xer_cons
#SBATCH --mail-type=FAIL
#SBATCH --mail-user=alia.donley@usu.edu
#SBATCH -o /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/logs/xer_cons_%j.out

module load samtools/1.16
module load bcftools/1.16
ml bwa

GENOME=/uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/ReferenceGenome/GCA_905404095.1_ilGlaAlex1.1_genomic.fna
BWAMEM2=/uufs/chpc.utah.edu/common/home/u6000989/source/bwa-mem2-2.0pre2_x64-linux/bwa-mem2
cd /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/xerces/vcf

# merge the 24 chromosome files, put them back in reference order
# Merged these beforehand in bash
#bcftools concat -Ou $(ls xer_alexis_chrom*.vcf.gz | sort -V) \
 # | bcftools sort -T ./sort_tmp -Oz -o xer_alexis_all_ref.vcf.gz
#bcftools index xer_alexis_all.vcf.gz

# filter: QUAL>10 (90% confidence), homozygous alt in more than half the samples
bcftools view -i 'QUAL>10 && COUNT(GT="AA") > N_SAMPLES/2' \
  -Oz -o xer_alexis_consensus_sites.vcf.gz xer_alexis_all_ref.vcf.gz
bcftools index xer_alexis_consensus_sites.vcf.gz

# apply to alexis to make the xerces-corrected genome
bcftools consensus -f $GENOME xer_alexis_consensus_sites.vcf.gz > xerces_corrected_alexis.fna

# index for every aligner you use
samtools faidx xerces_corrected_alexis.fna
bwa index xerces_corrected_alexis.fna
$BWAMEM2 index xerces_corrected_alexis.fna
```
output: 

# Alignment 

[08_align_own_xerces.sh](08_align_own_xerces.sh)
```
#!/bin/sh
#SBATCH --time=240:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=24
#SBATCH --mem=200G
#SBATCH --account=gompert-np
#SBATCH --partition=gompert-np
#SBATCH --job-name=xer_aln_own
#SBATCH --mail-type=FAIL,END
#SBATCH --mail-user=alia.donley@usu.edu
#SBATCH -o xer_aln_own_%j.out


module load samtools
## version 1.16

mkdir -p /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/own/bwamem2_cons
cd /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/own/bwamem2_cons

perl /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/BwaMem2ForkOwn.pl ../soapnuke/clean/*/*_1.fq.gz
```
Which ran: [BwaMem2ForkOwn.pl](BwaMem2ForkOwn.pl)
```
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
```
Here are the alignment rates for my own 8 samples, got these numbers by running the samtools flagstat command in BwaMem2ForkOwn.pl, and ran ```grep -H "mapped (" own/bwamem2_cons/*_xercons.flagstat.txt | grep -v primary``` to pull the % from it. These include soft clipped reads. 

| Sample | Mapped |
|------------|------------|
| 1_S1  | 98.26% |
| 2_S2  | 98.15% | 
| 3_S3  | 98.55% |
| 4_S4  | 94.32% |
| 5_S5  | 96.42% |
| 6_S6  | 98.21% |
| 7_S7  | 98.67% |
| 8_S8  | 97.42% |

# Removing PCR Duplicates w/ dedup
Using samtools (version 1.16) to remove PCR duplicates. Put MapQ>/ 20 (same threshold used in variant calling for confidently placed reads). Submitted [09_DedupOwnXer.sh](09_DedupOwnXer.sh):
```
#!/bin/sh
#SBATCH --time=72:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=8
#SBATCH --mem=96G
#SBATCH --account=gompert-np
#SBATCH --partition=gompert-np
#SBATCH --job-name=dedup_own
#SBATCH --mail-type=FAIL,END
#SBATCH --mail-user=alia.donley@usu.edu
#SBATCH -o /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/logs/%x_%j.out

module load samtools
## version 1.16
cd /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/own/bwamem2_cons
perl /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/DedupForkOwn.pl *_xercons.bam
```
Which ran: [DedupForkOwn.pl](DedupForkOwn.pl)
```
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
```
Output: own/bwamem2_cons/dedup_<id>_xercons.bam
To check coverage and bp by using these two commands:
```
for f in dedup_*_xercons.stats.txt; do
  echo "$f $(grep -m1 'READ:' $f | awk '{print $2}') reads, $(grep 'DUPLICATE TOTAL' $f | awk '{print $3}') duplicates"
done
```
and
```
module load samtools
for b in dedup_*_xercons.bam; do
  echo "$b $(samtools coverage -q 20 $b | awk 'NR>1{l+=$3; c+=$5; d+=$7*$3} END{printf "mean depth %.1fx, %.1f%% of genome covered", d/l, 100*c/l}')"
done
```
To get this:
| Sample | Reads | Duplication rate | Reads left | Mean depth | Genome covered |
|------------|------------|------------|------------|------------|------------|
| 1_S1  | 76.8M | 32.6% | 51.8M | 3.1x | 46.4% |
| 2_S2  | 101.4M | 40.1% | 60.7M | 3.4x | 48.4% |
| 3_S3  | 94.5M | 39.9% | 56.8M | 3.3x | 47.3% |
| 4_S4  | 30.3M | 57.8% | 12.8M | 0.4x | 14.7% |
| 5_S5  | 78.3M | 64.9% | 27.5M | 0.9x | 28.4% |
| 6_S6  | 114.4M | 18.7% | 93.1M | 6.1x | 53.0% |
| 7_S7  | 96.1M | 21.3% | 75.6M | 5.1x | 51.5% |
| 8_S8  | 97.1M | 42.4% | 55.9M | 2.5x | 41.4% |

# Variant Calling Own Samples
Submitted [10_VariantCall_own.sh](10_VariantCall_own.sh)
```
#!/bin/sh
#SBATCH --time=240:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=24
#SBATCH --mem=96G
#SBATCH --account=gompert-np
#SBATCH --partition=gompert-np
#SBATCH --job-name=bcf_own
#SBATCH --mail-type=FAIL,END
#SBATCH --mail-user=alia.donley@usu.edu
#SBATCH -o /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/logs/%x_%j.out

module load samtools
## version 1.16
module load bcftools
## version 1.16
cd /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/own/vcf
perl /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/BcfForkOwn.pl chrom*list
```
Which ran [BcfForkOwn.pl](BcfForkOwn.pl):
```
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
```


# Mapdamage
Decided we needed to run mapdamage on both sets of alignment methods to assess damage and softclipping. Went with bwaaln-sampe (paired end generation) takes the intermediate .sai files from the first step of alignemnt and converts them into a standard alignment file. 

## BWA-ALN sampe

## BWA-MEM2
Took my raw 8 samples, which were cleaned by soapnuke and merged them before alignment. Used (03_Merge_own_full.sh)[03_Merge_own_full.sh]
```
#!/bin/sh
#SBATCH --time=72:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --mem=64G
#SBATCH --account=usubio-kp
#SBATCH --partition=usubio-kp
#SBATCH --job-name=merge_full
#SBATCH -o /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/MapDamage/logs/%x_%j.out
#SBATCH --mail-type=FAIL,END
#SBATCH --mail-user=alia.donley@usu.edu


MD=/uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/MapDamage
cd $MD/merged_fastq

perl $MD/MergeFullForkOwn.pl 1_S1 2_S2 3_S3 4_S4 5_S5 6_S6 7_S7 8_S8

## summary: pairs in, pairs merged, % merged, insert size peak
echo -e "sample\tpairs_in\tpairs_merged\tpct_merged\tinsert_peak" > merge_summary.tsv

for s in 1_S1 2_S2 3_S3 4_S4 5_S5 6_S6 7_S7 8_S8; do
  L=${s}_fastp.log
  pin=$(grep -m1 -A1 "Read1 before filtering" $L | grep -oP 'total reads: \K[0-9]+')
  pm=$(grep -m1 "Read pairs merged" $L | grep -oP '[0-9]+$')
  pct=$(grep -m1 "% of original read pairs" $L | grep -oP '[0-9.]+%')
  ins=$(grep -m1 "Insert size peak" $L | grep -oP '[0-9]+$')
  echo -e "$s\t$pin\t$pm\t$pct\t$ins" >> merge_summary.tsv
done
```
Which ran: (MergeFullForkOwn.pl)[MergeFullForkOwn.pl]
```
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
```
Output folder: merged_fastq/
This gave a raw, fully merged....something. I can now align these samples to the corrected consensus genome (xerces to alexis). To do this, I used (04_align_merged_Xer_bwamem2.sh)[04_align_merged_xer_bwamem2.sh]:
```
#!/bin/bash
#SBATCH --time=240:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=14
#SBATCH --mem=320G
#SBATCH --account=gompert-kp
#SBATCH --partition=gompert-kp
#SBATCH --job-name=bwamem-merged
#SBATCH -o /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/MapDamage/logs/%x_%j.out
#SBATCH --mail-type=FAIL,END
#SBATCH --mail-user=alia.donley@usu.edu

ml samtools
cd /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/MapDamage/merged_bwamem2
perl ../BwaMem2MergedForkOwn.pl ../merged_fastq/*_merged.fq.gz
```
Which ran (BwaMem2MergedForkOwn.pl)[BwaMem2MergedForkOwn.pl]
```
#!/usr/bin/perl
#
# bwa-mem2 alignment of own xerces samples (fastp-MERGED reads, single-end)
# to the xerces-corrected alexis consensus genome
#
# usage (from MapDamage/merged_bwamem2): perl ../BwaMem2MergedForkOwn.pl ../merged_fastq/*_merged.fq.gz
#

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
```
output folder: merged_bwamem2/
Then ran dedup and mapDamage with (05_dedup_mapdamage_merged.sh)[05_dedup_mapdamage_merged.sh]
```
#!/bin/bash
#SBATCH --time=220:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --mem=128G
#SBATCH --account=gompert-np
#SBATCH --partition=gompert-np
#SBATCH --job-name=md-merged
#SBATCH -o /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/MapDamage/logs/%x_%j.out
#SBATCH --mail-type=FAIL,END
#SBATCH --mail-user=alia.donley@usu.edu


ml samtools
ml seqtk
## seqtk is used by mapDamage for dnacomp_genome.txt

MD=/uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/MapDamage
cd $MD/merged_bwamem2
perl ../DedupMapDamageMergedForkOwn.pl *_xercons_merged.bam

## one summary table for the screenshot
OUT=$MD/mapdamage_full_mem2/mapdamage_full_summary.tsv
echo -e "sample\tpct_merged\tpct_mapped\tpct_dup\tmedian_len\tCtoT_5p1\tCtoT_5p10\tGtoA_3p1\tGtoA_3p10\tDeltaS\tDeltaD\tLambda" > $OUT
for f in *_xercons_merged.flagstat.txt; do
  case $f in dedup_*) continue;; esac
  s=${f%_xercons_merged.flagstat.txt}
  d=$MD/mapdamage_full_mem2/$s
  mrg=$(grep -m1 "% of original read pairs" $MD/merged_fastq/${s}_fastp.log | grep -oP '[0-9.]+%')
  map=$(grep -m1 'mapped (' $f | sed 's/.*(\([0-9.]*\)%.*/\1/')
  dup=$(grep -m1 "DUPLICATE TOTAL" dedup_${s}_xercons_merged.stats.txt | awk '{print $3}')
  tot=$(grep -m1 "READ:" dedup_${s}_xercons_merged.stats.txt | awk '{print $2}')
  pdup=$(awk -v a=$dup -v b=$tot 'BEGIN{if(b>0) printf "%.1f", 100*a/b}')
  med=$(awk '!/^#/ && $2~/^[0-9]+$/ {n[$2]+=$3; t+=$3} END{c=0; for(l=1;l<=1000;l++){c+=n[l]; if(c>=t/2){print l; exit}}}' $d/lgdistribution.txt)
  f5=$d/5pCtoT_freq.txt; f3=$d/3pGtoA_freq.txt
  dmg="$(awk 'NR==2{print $2}' $f5)\t$(awk 'NR==11{print $2}' $f5)\t$(awk 'NR==2{print $2}' $f3)\t$(awk 'NR==11{print $2}' $f3)"
  st=$(awk -F, '{gsub(/"/,"")} NR==1{for(i=1;i<=NF;i++)c[$i]=i; next} $1=="Mean"{printf "%.4f\t%.4f\t%.3f", $c["DeltaS"], $c["DeltaD"], $c["Lambda"]}' $d/Stats_out_MCMC_iter_summ_stat.csv)
  echo -e "$s\t$mrg\t$map\t$pdup\t$med\t$dmg\t$st" >> $OUT
done
```
Which ran (DedupMapDamageMergedForkOwn.pl)[DedupMapDamageMergedForkOwn.pl]
```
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
```
output folder: merged_bwamem2/ (for the bams) and mapdamage_full_mem2/(results)
