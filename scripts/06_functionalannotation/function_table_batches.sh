#!/bin/bash
#SBATCH --job-name=05_function_table
#SBATCH --partition=normal.4h
#SBATCH --time=02:00:00
#SBATCH --cpus-per-task=4
#SBATCH --mem-per-cpu=10G
#SBATCH --output=logs/%x_%j.out

echo "setup: start $(date)"
source ~/.bashrc
conda activate rachis-moshpit-2026.7
set -euo pipefail
echo "setup: end $(date)"

python function_table_batches.py

echo "FUNCTIONAL ANNOTATION: DONE $(date)"
