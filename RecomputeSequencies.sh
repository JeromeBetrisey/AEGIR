#!/bin/bash

#=======================================
# Credits and explanations
#=======================================
# @ Jérôme Bétrisey (13 dec 2021)

# This script recomputes the failed sequences detected by the branch 1. It will create of copy of the file with the failed sequences that allows to run the branch 1 on another part of the grid while recomputing the sequences.


#==================================
# Customable options
#==================================
source config.sh


#======================================
# Main program
#======================================

# default values
TmpDir=tmp

# access host directory
go_to_grid

# make of temporary EndSeqFileName in case you want to use the other functionalities of AEGIR simultaneously
cd $DiagFolder/current
FileName=${EndSeqFileName%.*}
Ext=${EndSeqFileName##*.}
TmpEndSeqFileName=${FileName}_tmp.${Ext}
cp -f $EndSeqFileName $TmpEndSeqFileName
if [[ ! -d "$TmpDir" ]]; then
    mkdir $TmpDir
fi
mv $TmpEndSeqFileName $TmpDir
cd ../../

# read diagnostic file
DiagnosticFile=$path/$DiagFolder/current/$TmpDir/$TmpEndSeqFileName
if [[ ! -f "$DiagnosticFile" ]]; then
   exit 0
fi
while IFS= read -r line; do
    # skip commentaries beginning with the symbol "#"; should not occur
    [[ "$line" =~ ^#.*$ ]] && continue
    
    # skip blank lines; should not occur
    [[ -z "$line" ]] && continue
    
    # get problematic sequences
    array=($line)
    SeqName=${array[0]}
    
    if [[ ! -d "$SeqName" ]]; then
        echo " "
        echo "*** $SeqName is missing ***"
    else
        # access model directory
        cd $SeqName
        echo $SeqName

        # remove old files
        rm -f *.$ExtModels *.txt *.log *.mod *.xtg *.xtl *.gz
        rm -rf PMS_models

        # modify the cmd file
        if [ $ModifCmd = true ]; then
            python3 $root/ChangeCmd.py ${SeqName}.cmd $CmdOld $CmdNew
        fi

        # remove frequencies files if they were already computed
        if [[ -d "$DIR" ]]; then 
            cd $DIR
            rm -f *.$ExtFrequencies
            cd ../
        fi

        # recompute sequence
        haya $SeqName
        if ! [ -e ${SeqName}-0000.$ExtModels ]; then
            echo "*** Something went wrong -> ${SeqName}-0000.$ExtModels not found. ***"
            cd ../
            continue
        fi
        cles $SeqName
        summary $SeqName
        if [[ -f "${SeqName}-sum.txt" ]]; then
            store_PMS
        fi

        # exit model directory
        cd ../
    fi
   
done < "$DiagnosticFile"
