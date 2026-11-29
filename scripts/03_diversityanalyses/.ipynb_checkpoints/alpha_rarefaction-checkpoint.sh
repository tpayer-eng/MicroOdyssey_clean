#!/bin/bash
#SBATCH --job-name=rarefaction
#SBATCH --mail-type=END
#SBATCH --partition=normal.4h
#SBATCH --time=03:00:00
#SBATCH --cpus-per-task=3
#SBATCH --mem-per-cpu=10G


# this script was also run on the euler cluster in order to exploit the computational resources available
# the output qzv was again scp'd to jupyterhub for visual inspection


echo "setup: start $(date)"

source ~/.bashrc

# note: needed to setup new environment, since other one didn't contain qiime2 diversity, longitudinal etc plugins
conda activate /cluster/scratch/tpayer/envs/rachis-qiime2-2026.7

# again avoiding time waste by making script stop executing as soon as something fails
set -euo pipefail

TAXONOMY="../../output/taxonomic_classification"
OUT="../../output/alpha_diversity"
mkdir -p $OUT
echo "setup: end $(date)"

echo "alpha rarefaction: start $(date)"
# max depth: s. read summary qzv file (01_expl_dataanalysis)
# iterations: according to usually applied default
qiime diversity alpha-rarefaction \
  --i-table $TAXONOMY/bracken-table.qza \
  --p-iterations 5 \
  --p-max-depth 18000000 \
  --m-metadata-file $OUT/metadata.tsv \
  --o-visualization $OUT/alpha-rarefaction.qzv
echo "alpha rarefaction: end $(date)"



