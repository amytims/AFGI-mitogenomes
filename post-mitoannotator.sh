#!/bin/bash

file=$1
outdir=$2

mkdir -p $outdir 
home=$(pwd)
#for i in $(ls ~/Mary_cod_mt/03_annotations/617*/*.tar.gz); do 
	#go into the directory
	cd $(dirname "$file")

	echo "entered parent dir"
	# extract the tar.gz
	tar -xzvf $(basename $file)
	echo "extracted tar.gz"

	# put the pdf plot in it
	mv ./*plot.pdf ./*.mitoannotator/
	echo "moved plot"

	# go into subdirectory
	cd $(ls *.mitoannotator/ -d)
	echo "entered subdir"

	# edit the file names to match the sequence name
	sample=$(cat seq.fasta | head -n1 | sed 's/>//')
	mv seq.fasta ${sample}_seq.fasta
	mv seq.gbk ${sample}_seq.gbk
	mv seq.NCBI.txt ${sample}_seq.NCBI.txt
	mv seq.raw.fasta ${sample}_seq.raw.fasta
	mv seq.txt ${sample}_seq.txt
	mv seq_genes.fa ${sample}_seq_genes.fa
	echo "edited file names"

	# leave directory
	cd ..
	echo "left subdir"

	new=$(basename $file | sed "s/.tar.gz/_FINAL.tar.gz/g")
	echo $new

	# compress directory again
	tar -czvf "$outdir/$new" -C ./*.mitoannotator/ .

	cd $home
#done