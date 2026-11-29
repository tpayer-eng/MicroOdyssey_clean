# this code was run on the euler cluster for reasons of computational resources
sbatch --ntasks=1 --cpus-per-task=1 --time=24:00:00 --mem-per-cpu=2048 --wrap="cp /cluster/scratch/fkerff/MicroOdyssey/reads.qza ."
