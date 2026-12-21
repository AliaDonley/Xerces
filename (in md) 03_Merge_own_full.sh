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
