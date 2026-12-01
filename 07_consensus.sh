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
