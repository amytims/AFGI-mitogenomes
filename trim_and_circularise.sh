#!/bin/bash 

file=$1
outdir=$2

mkdir $outdir

# if file is an archive, decompress it (keeping OG file for now)
if [[ "$file" == *.gz ]]; then
    echo "$file is a .gz archive"
	gunzip $file -k
	file=$(echo $file | sed "s/.gz//g")
fi

# get the file extension (.fa/.fasta)
ext=${file##*.}

# get name for trimmed file
circ="${outdir}/$(basename $file | sed "s/.${ext}/_trimmed.${ext}/g")"

# what are our trimming parameters?
trim=$(apptainer exec docker://quay.io/biocontainers/mitobim:1.9.1--hdfd78af_1 circules.py -f $file | grep -Eo "'-l [0-9]+'" | sed "s/'//g")

if [[ -z $trim ]]; then
	echo "no overlapping ends found in $file. Exiting..."
	exit 1
fi

# what's our final trimmed file?
final=$(apptainer exec docker://quay.io/biocontainers/mitobim:1.9.1--hdfd78af_1 circules.py -f $file $trim | grep -Eo "'circular.circular.[0-9]+.fasta'" |sed "s/'//g") 

# save it with a sensible name
mv $final $circ

# fix the typo that circules contains
sed -i 's/ciruclar/circular/g' $circ

# get rid of any intermediate files from circules
rm ./circular.*.for-testing.fasta