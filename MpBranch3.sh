#!/bin/bash

#=======================================
# Credits and explanations
#=======================================
# @ Jérôme Bétrisey (10 March 2021)

# This script allows to "parallelize" the branch 3. It can be called from RunSbatch.sh to submit it to the sbatch system.

#==================================
# Customable options
#==================================
source config.sh


#======================================
# Main program
#======================================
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

# access the host directory
go_to_grid


#========================
# Setup
#========================
# default values
OptionsFile=Options         # name of the file with the check options
SafetyFile=Safety           # name of the file to check if the code ran until the end


#========================
# Create diag. files
#========================
# create diagnostic folder
if [[ ! -d "$DiagFolder" ]]; then
    mkdir $DiagFolder
fi

# go in diagnostic folder
cd $DiagFolder

# create current directory with the latest diagnostic files
if [[ ! -d "current" ]]; then
    mkdir current
fi    
cd current
BaseDir=$(pwd)

# create options file
if [[ ! -f "$OptionsFile" ]]; then
    touch $OptionsFile
fi
Date=$(date +'%d.%m.%Y-%H:%M:%S')
if [ $FourParams = true ]; then
    echo "$Date | $Mmin $Mmax $Xmin $Xmax $Zmin $Zmax $Omin $Omax" >> $OptionsFile
else
    echo "$Date | $Mmin $Mmax $Xmin $Xmax $Zmin $Zmax" >> $OptionsFile
fi

# create safety file
if [[ ! -f "$SafetyFile" ]]; then
    touch $SafetyFile
fi

# create files for branch 3
if [[ ! -f "$FailedIDFileName" ]]; then
    touch $FailedIDFileName
fi

# exit diagnostic folder
cd ../../



#========================
# Freqfiles check
#========================
function core_check {
    # go into subdirectory
    cd $model 
    
    # sanity check    
    if [[ ! -d "$DIR" ]]; then # AIMSG is missing
        echo "$model [skipped]" >> $BaseDir/$FailedIDFileName
        cd ../
        return
    fi
    cd $DIR
            
    # check mode identification
    for z in `ls -d *.$ExtFrequencies`; do
        python3 $root/CheckModeID.py $z $lmax >> $BaseDir/$FailedIDFileName
    done
        
    # exit subdirectory
    cd ../../
}

# Main loop
if [ $FourParams = true ]; then
    for model in `ls -d M$9*X*`; do
        core4params core_check
    done
else
    for model in `ls -d M$7*X*`; do
        core3params core_check
    done
fi


#========================
# Safety check
#========================
Date=$(date +'%d.%m.%Y-%H:%M:%S')
echo "$Date | Branch 3" >> $BaseDir/$SafetyFile
