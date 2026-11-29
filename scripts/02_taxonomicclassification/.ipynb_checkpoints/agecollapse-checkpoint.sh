#!/bin/bash
#SBATCH --job-name=agecollapse
#SBATCH --partition=normal.4h
#SBATCH --time=00:20:00
#SBATCH --cpus-per-task=1
#SBATCH --mem-per-cpu=5G

echo "setup: start $(date)"
source ~/.bashrc
conda activate rachis-moshpit-2026.7

# again avoid time loss in case of failing script
set -euo pipefail

META="../../data/raw"
OUT="../../output/taxonomic_classification/byage"

echo "setup: end $(date)"


echo "collapsing feature teable by age timepoint: start $(date)"
# method of collapsing not very decisive (could choose mean, sum, etc) - went for sum
qiime feature-table group \
  --i-table $OUT/bracken-table.qza \
  --p-axis sample \
  --m-metadata-file $META/metadata.tsv \
  --m-metadata-column host_age \
  --p-mode sum \
  --o-grouped-table $OUT/table-bytimepoint.qza
echo "collapsing feature teable by age timepoint: end $(date)"

echo "creating barplot: start $(date)"
qiime taxa barplot \
  --i-table $OUT/table-bytimepoint.qza \
  --i-taxonomy $OUT/bracken-taxonomy.qza \
  --o-visualization $OUT/barplot-bytimepoint.qzv
echo "creating barplot: end $(date)"