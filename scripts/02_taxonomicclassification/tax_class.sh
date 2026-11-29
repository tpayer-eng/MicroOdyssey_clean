#!/bin/bash
#SBATCH --job-name=02_taxclass
#SBATCH --partition=normal.120h
#SBATCH --time=24:00:00
#SBATCH --cpus-per-task=12
#SBATCH --mem-per-cpu=16G
#SBATCH --tmp=40G
#SBATCH --mail-type=END,FAIL
#SBATCH --output=logs/%x_%j.out


echo "setup: start $(date)"

source ~/.bashrc
conda activate rachis-moshpit-2026.7

# ensure script stops running immediately when a command fails (i.e. has non-zero exit status) --> avoid time waste 
set -euo pipefail

READS="../../data/raw/reads.qza"             
META="../../data/raw/metadata.tsv"
OUT="../../output/02_taxonomicclassification"

# we are interested in the entire gut microbiome, not just bacteria
# (uncapped version would probably hit ceiling of computational feasibility)
DB_COLLECTION=pluspf16

# see readsummary.qzv (panel "interactive quality plot")
READ_LEN=150               

# speed up taxonomic classification
THREADS=${SLURM_CPUS_PER_TASK:-12}

# make temporary directory for data storage
export TMPDIR=${SLURM_TMPDIR:-/tmp}

# diagnose failed (and completed) script
mkdir -p "$OUT" logs

echo "setup: end $(date)"



echo "load Kraken2 + Bracken DB: start $(date)"
# if script was run previously and failed after database loading, don't rerun completed step
if [ ! -f "$OUT/kraken2-db.qza" ] || [ ! -f "$OUT/bracken-db.qza" ]; then
  mosh database fetch-kraken-db \
    --p-collection "$DB_COLLECTION" \
    --o-kraken2-db "$OUT/kraken2-db.qza" \
    --o-bracken-db "$OUT/bracken-db.qza" \
    --verbose
else
  echo "DBs exist, skipping"
fi
echo "load Kraken2 + Bracken DB: end $(date)"



echo "classify reads using kraken2 action: start $(date)"
mosh annotate classify-kraken2 \
  --i-seqs "$READS" \
  --i-kraken2-db "$OUT/kraken2-db.qza" \
  --p-threads "$THREADS" \
  --p-confidence "$CONFIDENCE" \
  --p-memory-mapping False \
  --o-reports "$OUT/kraken2-reports.qza" \
  --o-outputs "$OUT/kraken2-outputs.qza" \
  --verbose
echo "classify reads using Kraken2 action: end $(date)"


echo "re-estimate read abundances using bracken action: start $(date)"
# re-estimate at species rank (--p-level S argument)
mosh annotate estimate-bracken \
  --i-kraken-reports "$OUT/kraken2-reports.qza" \
  --i-bracken-db "$OUT/bracken-db.qza" \
  --p-read-len "$READ_LEN" \
  --p-level S \
  --o-reports "$OUT/bracken-reports.qza" \
  --o-taxonomy "$OUT/bracken-taxonomy.qza" \
  --o-table "$OUT/bracken-table.qza" \
  --verbose
echo "re-estimate read abundances using bracken action: end $(date)"
  

echo "create barplot: start $(date)"
qiime taxa barplot \
  --i-table "$OUT/bracken-table.qza" \
  --i-taxonomy "$OUT/bracken-taxonomy.qza" \
  --m-metadata-file "$META" \
  --o-visualization "$OUT/bracken-barplot.qzv"
  echo "create barplot: end $(date)"

echo "TAXONOMIC CLASSIFICATION DONE $(date)"