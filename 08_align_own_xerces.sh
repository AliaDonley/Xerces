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
