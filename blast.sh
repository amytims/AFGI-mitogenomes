#!/bin/bash
#SBATCH --job-name=blast.sh
#SBATCH --time=2:00:00
#SBATCH --cpus-per-task=48
#SBATCH --ntasks=1
#SBATCH --mem=72g
#SBATCH --out=afgi-mitogenomes/logs/blast_%j.out

# load singularity
module load pawseyenv/2025.08 singularity/4.1.0-nohost

# for each row in the config file:
for i in {1..15}; do

	FILE_NUM=$(awk -v i="$i" 'NR==i' config.txt | cut -d, -f2)
	echo $FILE_NUM

	MITO_REF=$(awk -v i="$i" 'NR==i' config.txt | cut -d, -f3)
	echo $MITO_REF

	MITO_CODE=$(awk -v i="$i" 'NR==i' config.txt | cut -d, -f4)
	echo $MITO_CODE

	MITO_DIR=$(realpath $(echo "afgi-mitogenomes/mitohifi_refs/${MITO_REF}" | sed 's/ /_/g'))
	echo $MITO_DIR

	MEGAHIT=$(realpath $(ls megahit/${FILE_NUM}_*/final.contigs.fa))
	echo $MEGAHIT

	FILTERED=$(realpath afgi-mitogenomes/${FILE_NUM}_filtered.fasta)
	echo $FILTERED
	
	if [ ! -d "$MITO_DIR" ]; then
	# download the mito reference if it doesn't exist
	singularity exec docker://ghcr.io/marcelauliano/mitohifi:master \
		findMitoReference.py \
			--species "$MITO_REF" \
			--outfolder $MITO_DIR
	fi

	# get paths to .fasta and .gb files
	FASTA=$(realpath ${MITO_DIR}/*.fasta)
	echo $FASTA

	GB=$(realpath ${MITO_DIR}/*.gb)
	echo $GB

	# make blast db
	singularity exec docker://ghcr.io/marcelauliano/mitohifi:master \
		makeblastdb \
			-in $FASTA -dbtype nucl

	# blast megahit output contigs to find candidate mitogenomes
	singularity exec docker://ghcr.io/marcelauliano/mitohifi:master \
		blastn \
			-query $MEGAHIT \
			-db $FASTA \
			-num_threads 48 \
			-out afgi-mitogenomes/${FILE_NUM}_blast_contigs.blastn \
			-outfmt 6

	# extract matched sequences
	cut -f1 afgi-mitogenomes/${FILE_NUM}_blast_contigs.blastn | sort | uniq |
	singularity exec docker://quay.io/biocontainers/seqkit:2.14.0--hb192632_0 \
		seqkit grep -f - $MEGAHIT > $FILTERED

	# make dir for mitohifi output and move there
	mkdir -p /home/atims/get-organelle/afgi-mitogenomes/blastn/${FILE_NUM}
	cd /home/atims/get-organelle/afgi-mitogenomes/blastn/${FILE_NUM}

	# run mitohifi
	singularity exec docker://ghcr.io/marcelauliano/mitohifi:master \
		mitohifi.py -c $FILTERED \
		-f $FASTA -g $GB -o $MITO_CODE -t 12

	# go back to home dir
	cd /home/atims/get-organelle
done
