#!/bin/bash

#=======================================
# Credits and explanations
#=======================================
# @ Jérôme Bétrisey (13 Dec 2021)

# This script calls the CLES and LOSC functions to compute the frequencies. The branch 1 is the general routines where you give the extrema of the free variables and the script will launch all the computations. The branch 2 is dedicated to the script RecomputeFrequencies.sh. 

#==================================
# Customable options
#==================================
source config.sh


#==================================
# Main program
#==================================
# get branch number
branch=$1
if [[ $# -eq 0 ]] ; then
    echo '*** Error: you forgot the branch number ***'
    exit 1
fi

# function that calls the CLES and LOSC commands for branch 1
function getfreq_b1 {
    # go into subdirectory
    cd $model
     
    # create host directory for the .freq files
    mkdir -p $DIR

    # compute the frequencies files
    for x in `list_models | cut -d "-" -f 2 | cut -d "." -f 1`; do
        # call the cles and osc functions    
        addatmos ${model}-${x}.$ExtModels
        cles2osc ${model}-atm-${x}.$ExtModels
        targetfreqL42 ${model}-atm-${x}.mod $lmax

        # move the .freq in the dedicated directory      
        mv ${model}-atm-${x}.$ExtFrequencies ./$DIR/ 
   
        # remove unwanted files
        rm -f ${model}-atm-${x}.$ExtModels
        rm -f ${model}-atm-${x}.mod
    done

    # exit subdirectory
    cd ../
}

# function that calls the CLES and LOSC commands for branch 2
function getfreq_b2 {
    # call the cles and osc functions    
    addatmos ${model}-${x}.$ExtModels
    cles2osc ${model}-atm-${x}.$ExtModels
    targetfreqL42 ${model}-atm-${x}.mod $lmax

    # move the .freq in the dedicated directory      
    mv ${model}-atm-${x}.$ExtFrequencies ./$DIR/ 
   
    # remove unwanted files
    rm -f ${model}-atm-${x}.$ExtModels
    rm -f ${model}-atm-${x}.mod
}



#===============
# Branch 1
#===============
if [ $branch = 1 ]; then
    # get extrema from terminal
    Mmin=$2
    Mmax=$3
    Xmin=$4
    Xmax=$5
    Zmin=$6
    Zmax=$7
    if [ $FourParams = true ]; then
        Omin=$8
        Omax=$9
        if [[ $# -lt 9 ]] ; then
            echo '*** Error: wrong number of arguments ***'
            exit 1
        fi

        # access the host directory
        go_to_grid

        # iteration over the subdirectories
        for model in `ls -d M*X*`; do          
            core4params getfreq_b1
        done
    else
        if [[ $# -lt 7 ]] ; then
            echo '*** Error: wrong number of arguments ***'
            exit 1
        fi

        # access the host directory
        go_to_grid

        # iteration over the subdirectories
        for model in `ls -d M*X*`; do          
            core3params getfreq_b1
        done
    fi



#===============
# Branch 2
#===============
elif [ $branch = 2 ]; then
    # get arguments from terminal
    model=$2
    min=$3
    max=$4
    if [[ $# -lt 4 ]] ; then
        echo '*** Error: wrong number of arguments ***'
        exit 1
    fi
    
    # go to sequence directory
    if ! cd $path/$model/; then
        exit 1
    fi
    
    # create host directory for the freqfiles if missing
    if [[ ! -d "$DIR" ]]; then
        mkdir $DIR
    fi
    
    # Compute the frequencies files
    for x in `list_models | cut -d "-" -f 2 | cut -d "." -f 1`; do
        if [ "$x" -ge "$min" ] && [ "$x" -le "$max" ]; then
            getfreq_b2
        fi
    done


#===============
# Safety
#===============
else
    echo "*** Error: Unrecognized branch number ***"
fi        
