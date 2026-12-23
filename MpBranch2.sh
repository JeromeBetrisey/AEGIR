#!/bin/bash

#=======================================
# Credits and explanations
#=======================================
# @ Jérôme Bétrisey (10 March 2021)

# This script allows to "parallelize" the branch 2. It can be called from RunSbatch.sh to submit it to the sbatch system.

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

# create files for branch 2 if missing
if [[ ! -f "$SummaryFileName" ]]; then
    touch $SummaryFileName
fi
if [[ ! -f "$MissingFreq" ]]; then
    touch $MissingFreq
fi

# exit diagnostic folder
cd ../../



#========================
# Freqfiles check
#========================
function core_check {
    # temporary counters
    tmp_cnt_unwanted_extension=0
    tmp_cnt_empty_freq=0

    # go into subdirectory
    cd $model

    # compute the number of models (excluding the atm to avoid counting a model twice)
    cnt_dat=$(list_models | wc -l)

    # check if AIMSG exists
    if [[ ! -d "$DIR" ]]; then
    # AIMSG is missing
        python3 $root/GetMissingFreqFiles.py $model 1 $ExtModels $ExtFrequencies >> $BaseDir/$MissingFreq
        echo "$model 1 s" >> $BaseDir/$SummaryFileName
 
    # AIMSG is present
    else
        # check that AIMSG is not empty
        if [ -n "$(ls -A $DIR)" ]; then
        # AIMSG is not empty
            # go into the host directory for the .freq files
            cd $DIR
        
            # check that there is only .freq files
            for File in *; do
                ext="${File##*.}"       
                if [ "$ext" != "$ExtFrequencies" ]; then
                    let tmp_cnt_unwanted_extension=tmp_cnt_unwanted_extension+1
                fi
            done
        
            # check the size of the .freq file and compute the number of .freq files
            cnt_freq=0
            for z in `ls -d *.$ExtFrequencies`; do
                let cnt_freq=cnt_freq+1
                FileSizeBytes=$(($(wc -c < "$z")))
                if [ "$FileSizeBytes" -lt "$CutOffFreqFile" ]; then
                    let tmp_cnt_empty_freq=tmp_cnt_empty_freq+1
                    tmp_empty_freq=${z##*-}
                    nb_empty_freq=${tmp_empty_freq%.*}
                    if [ ${nb_empty_freq:0:1} -eq 0 ]; then # 0xxx -> xxx
                        nb_empty_freq=${nb_empty_freq:1}
                    fi
                    echo "$model $nb_empty_freq $nb_empty_freq" >> $BaseDir/$MissingFreq
                fi
            done

            # check that the number of .dat files matches the one of .freq files
            if [ $cnt_dat -ne $cnt_freq ]; then
                echo "$model 5 s" >> $BaseDir/$SummaryFileName
                python3 $root/GetMissingFreqFiles.py $model 2 $ExtModels $ExtFrequencies >> $BaseDir/$MissingFreq
            fi
            
            # write in diagnostic text file
            if [ "$tmp_cnt_unwanted_extension" -eq "1" ]; then
                echo "$model 3 s" >> $BaseDir/$SummaryFileName
            fi
            if [ "$tmp_cnt_unwanted_extension" -gt "1" ]; then
                echo "$model 3 m" >> $BaseDir/$SummaryFileName
            fi
            if [ "$tmp_cnt_empty_freq" -eq "1" ]; then
                echo "$model 4 s" >> $BaseDir/$SummaryFileName
            fi
            if [ "$tmp_cnt_empty_freq" -gt "1" ]; then
                echo "$model 4 m" >> $BaseDir/$SummaryFileName
            fi                   

            # exit host directory for the .freq files
            cd ../

        # AIMSG is empty
        else
            # call python script for fast .freq recomputation
            cd $DIR
            python3 $root/GetMissingFreqFiles.py $model 2 $ExtModels $ExtFrequencies >> $BaseDir/$MissingFreq
            cd ../

            # write in diagnostic text file
            echo "$model 2 s" >> $BaseDir/$SummaryFileName
        fi
    # fi that ends the if else boucle that checks if AIMSG exists  
    fi

    # exit subdirectory
    cd ../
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
echo "$Date | Branch 2" >> $BaseDir/$SafetyFile
