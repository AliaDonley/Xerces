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
