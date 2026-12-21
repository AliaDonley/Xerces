#!/bin/bash
#SBATCH --time=300:00:00
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --mem=320G
#SBATCH --account=gompert-np
#SBATCH --partition=gompert-np
#SBATCH --job-name=bwamem-merged
#SBATCH -o /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/MapDamage/logs/%x_%j.out
#SBATCH --mail-type=FAIL,END
#SBATCH --mail-user=alia.donley@usu.edu


ml samtools

cd /uufs/chpc.utah.edu/common/home/u6047808/Xerces/ADXerces/MapDamage/merged_bwamem2
perl ../BwaMem2MergedForkOwn.pl ../merged_fastq/*_merged.fq.gz
