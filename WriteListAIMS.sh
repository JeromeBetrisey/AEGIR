#!/bin/bash

#=======================================
# Credits and explanations
#=======================================
# @ Jérôme Bétrisey (31 jan 2022)

# This script creates the list file for AIMS. You must have run MpBuildTrackFolder.sh before.

# Warning: the variable ListFileName must match the name in generateList.f95 (do not forget to recompile), works with
# the append mode in generateList.f95

#===========================================
# Customable options
#===========================================
source config.sh


#===========================================
# Routines
#===========================================
function core_make_list {
    $AimsFolder/generateList.exe $model
}


#===========================================
# Main program
#===========================================

#========================
# Setup
#========================
# access the tracks directory
if ! cd $path/$DirTracks; then
    echo "*** Error: no tracks folder found, run MpBuildTrackFolder.sh first ***"
    exit 1
fi

# create list file
if [[ -f "$ListFileName" ]]; then
    cp /dev/null $ListFileName
else
    touch $ListFileName
fi


#========================
# Write list file
#========================
# write first line
echo "$path .$ExtFrequencies" >> $path/$DirTracks/$ListFileName

# main loop
if [ $All == true ]; then
    for model in `ls -d M$2*X*`; do
        core_make_list
    done
else
    if [ $FourParams = true ]; then
        for model in `ls -d M$2*X*`; do
            core4params core_make_list
        done
    else
        for model in `ls -d M$2*X*`; do
            core3params core_make_list
        done
    fi
fi


#========================
# Copy list file in AIMS
#========================
cp -f $ListFileName $AimsFolder/
echo " "
echo "-> $ListFileName copied in $AimsFolder"             
