#!/bin/bash

#=======================================
# Credits and explanations
#=======================================
# @ Jérôme Bétrisey (14 March 2022)

# This code runs an adapted version of the summary command from CLES to have the required data for AIMS. It copies the newly
# generated summary files in a tracks folder.


#=======================================
# Customable options
#=======================================
source config.sh


#=======================================
# Main program
#=======================================
if [ $FourParams = true ]; then
    Mmin=$1                        # Minimal mass step to check (included)
    Mmax=$2                        # Maximal mass step to check (included)
    Xmin=$3                        # Minimal X step to check (included)
    Xmax=$4                        # Maximal X step to check (included)
    Zmin=$5                        # Minimal Z step to check (included)
    Zmax=$6                        # Maximal Z step to check (included)
    Omin=$7                        # Minimal Ov step (included) 
    Omax=$8                        # Maximal Ov step (included)
    if [[ $# -lt 8 ]] ; then
        echo '*** Error: wrong number of arguments ***'
        exit 1
    fi
else
    Mmin=$1                        # Minimal mass step to check (included)
    Mmax=$2                        # Maximal mass step to check (included)
    Xmin=$3                        # Minimal X step to check (included)
    Xmax=$4                        # Maximal X step to check (included)
    Zmin=$5                        # Minimal Z step to check (included)
    Zmax=$6                        # Maximal Z step to check (included)
    if [[ $# -lt 6 ]] ; then
        echo '*** Error: wrong number of arguments ***'
        exit 1
    fi
fi


#========================
# Setup
#========================
# access the host directory
go_to_grid

# create host directory for the summary files
if [[ ! -d "$DirTracks" ]]; then
    mkdir $DirTracks
fi

# get base directory
BaseDir=$(pwd)


#========================
# Compute summary file
#========================
function core_tracks {
    # go into subdirectory
    cd $model

    # compute the summary for AIMS and copy it in the tracks folder
    echo $model
    summaryAIMS $model
    cp ${model}-sum.txt $BaseDir/$DirTracks

    # exit subdirectory
    cd ../
}


# Main loop
if [ $FourParams = true ]; then
    for model in `ls -d M$9*X*`; do
        core4params core_tracks
    done
else
    for model in `ls -d M$7*X*`; do
        core3params core_tracks
    done
fi

# purely cosmetic
echo ' '                
