#!/bin/bash

#=======================================
# Credits and explanations
#=======================================
# @ Jérôme Bétrisey (14 feb 2021)

# This script recomputes the missing frequencies files detected by the branch 2. It will create of copy of the file with the missing frequencies files that allows to run the branch 2 on another part of the grid while recomputing the frequencies files.


#==================================
# Customable options
#==================================
source config.sh


#======================================
# Main program
#======================================
# pre-formatting for $FailedIDFileName
branch=$1
if [ "$branch" = ID ]; then
    DiagFileID=$path/$DiagFolder/current/$FailedIDFileName
    while IFS= read -r line; do
        # skip commentaries beginning with the symbol "#"; should not occur
        [[ "$line" =~ ^#.*$ ]] && continue
    
        # skip blank lines; should not occur
        [[ -z "$line" ]] && continue

        # skip sequences without frequencies folder, they are handled by the branch 2
        [[ "$line" == *"[skipped]"* ]] && continue

        # copy problematic ID in $MissingFreq
        A=($line)
        model=${A[0]%%-*}

        # skip the files that were already automatically corrected by the branch 3 (their identification is now correct)
        FreqFile=$path/$model/$DIR/${A[0]}.$ExtFrequencies
        [[ -z "$(python3 $root/CheckModeID.py $FreqFile $lmax)" ]] && continue

        nb=${A[0]##*-}
        if [ ${nb:0:1} = 0 ]; then
            nb=${nb:1}
        fi
        echo "$model $nb $nb" >> $path/$DiagFolder/current/$MissingFreq

    done < "$DiagFileID"

    exit 0
fi

# default values
TmpDir=tmp

# create a temporary MissingFreq in case you want to use the other functionalities of AEGIR simultaneously
if ! cd $path/$DiagFolder/current; then
    echo "*** Error: no diagnostic found, run the branch 2 first ***"
    exit 1
fi
FileName=${MissingFreq%.*}
Ext=${MissingFreq##*.}
TmpMissingFreq=${FileName}_tmp.${Ext}
cp -f $MissingFreq $TmpMissingFreq
if [[ ! -d "$TmpDir" ]]; then
    mkdir $TmpDir
fi
mv $TmpMissingFreq $TmpDir
cd $root

# read diagnostic file
DiagnosticFile=$path/$DiagFolder/current/$TmpDir/$TmpMissingFreq
if [[ ! -f "$DiagnosticFile" ]]; then
   exit 0
fi
while IFS= read -r line; do
    # skip commentaries beginning with the symbol "#"; should not occur
    [[ "$line" =~ ^#.*$ ]] && continue
    
    # skip blank lines; should not occur
    [[ -z "$line" ]] && continue
    
    # compute the missing freqfiles
    array=($line)
    $root/GetFrequencies.sh 2 ${array[0]} ${array[1]} ${array[2]}
    
done < "$DiagnosticFile"
