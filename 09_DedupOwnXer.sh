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
09_DedupOwnXer.sh (END)
