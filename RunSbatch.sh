#!/bin/bash

#=======================================
# Credits and explanations
#=======================================
# @ Jérôme Bétrisey (3 May 2021)

# This code is designed to run computations on a cluster with the sbatch command of the Slurm Workload Manager. The tasks implemented 
# are: MpGenerateGrid, GetFrequencies, MpBranch2, MpBranch3, RedoSeq, RedoFreq, MpGetTracks. Please adapt the time and memory variables 
# to your needs.
#
# Call with ./RunSbatch.sh to run the task on the whole range of config.sh, or with ./RunSbatch.sh Mmin Mmax to restrict the masses.
# RedoSeq and RedoFreq use the diagnostic files and not the range.


#=======================================
# Customable options
#=======================================
source config.sh
task=None
DryRun=true                     # if true, only prints the sbatch commands. Put false to submit the jobs
# Sbatch options
partition=my_partition          # partition(s) of the cluster, e.g. p1,p2
mail=None                       # mail for the END and FAIL flags; put None to disable
out=/dev/null                   # ouput file
err=/dev/null                   # error file  | slurm-%j.err   


#===========================================
# Main program
#===========================================
# default values
BaseDir=$(pwd)
DiagPath=$path/$DiagFolder/current     # Path to the diagnostic files (only for tasks MpBranch2 and MpBranch3)
OptionsFile=Options                    # Name of the file with the options
SafetyFile=Safety                      # Name of the file to check if the code ran until the end
LegalTasks=(MpGenerateGrid GetFrequencies MpBranch2 MpBranch3 RedoSeq RedoFreq MpGetTracks)   # Supported tasks

# function that submits a job: submit "resources options" script arguments
function submit {
    options="-p $partition --ntasks=1 $1 --output=$out --error=$err"
    if [ $mail != None ]; then
        options="$options --mail-type=END,FAIL --mail-user=$mail"
    fi
    shift
    let cnt=cnt+1
    if [ $DryRun = true ]; then
        echo sbatch $options "$@"
    else
        sbatch $options "$@"
    fi
}


#======================
# Warnings
#======================
if [ $task == None ]; then
    echo "*** Error: please specify the task"
    exit 1
fi

flag_wrong_task=true
END=${#LegalTasks[@]}
for ((i=0;i<END;i++)); do
    if [ $task = ${LegalTasks[i]} ]; then
       flag_wrong_task=false 
    fi
done
if [ $flag_wrong_task = true ]; then
    echo "*** Error: unrecognised task"
    exit 1
fi


#======================
# Range
#======================
if [[ $# -eq 2 ]]; then
    Mmin=$1
    Mmax=$2
elif [[ $# -ne 0 ]]; then
    echo "*** Error: wrong number of arguments. Expected: none, or Mmin Mmax ***"
    exit 1
fi
ListM=$(grid_values $Mmin $Mstep $Mmax)
ListX=$(grid_values $Xmin $Xstep $Xmax)
ListZ=$(grid_values $Zmin $Zstep $Zmax)
if [ $FourParams = true ]; then
    RangeO="$Omin $Omax"
    ListO=$(grid_values $Omin $Ostep $Omax)
else
    RangeO=""
    ListO=None
fi
cnt=0


#======================
# Task GenerateGrid
#======================
if [ $task == MpGenerateGrid ]; then
    m=3G
    t=12:00:00

    for Z0 in $ListZ; do
        for Ov in $ListO; do
            if [ $FourParams = true ]; then ArgO="$Ov $Ov"; else ArgO=""; fi
            submit "--mem=$m --time=$t" MpGenerateGrid.sh $Mmin $Mmax $Xmin $Xmax $Z0 $Z0 $ArgO
        done
    done
fi


#======================
# Task GetFrequencies
#======================
if [ $task == GetFrequencies ]; then
    m=100 # in MB
    t=08:00:00

    for Mass in $ListM; do
        for X0 in $ListX; do
            for Z0 in $ListZ; do
                for Ov in $ListO; do
                    if [ $FourParams = true ]; then ArgO="$Ov $Ov"; else ArgO=""; fi
                    submit "--mem=$m --time=$t" GetFrequencies.sh 1 $Mass $Mass $X0 $X0 $Z0 $Z0 $ArgO
                done
            done
        done
    done
fi


#======================
# Task MpBranch2
#======================
if [ $task == MpBranch2 ]; then
    # create required files
    if [ $DryRun != true ]; then
        mkdir -p $DiagPath
        cd $DiagPath
        rm -f $SummaryFileName $MissingFreq $OptionsFile $SafetyFile
        touch $SummaryFileName $MissingFreq $OptionsFile $SafetyFile
        cd $BaseDir
    fi

    t=10:00:00
    m=100 # in MB

    for Mass in $ListM; do
        for X0 in $ListX; do
            submit "--mem=$m --time=$t" MpBranch2.sh $Mass $Mass $X0 $X0 $Zmin $Zmax $RangeO
        done
    done
fi


#======================
# Task MpBranch3
#======================
if [ $task == MpBranch3 ]; then
    # create required files
    if [ $DryRun != true ]; then
        mkdir -p $DiagPath
        cd $DiagPath
        rm -f $FailedIDFileName $OptionsFile $SafetyFile
        touch $FailedIDFileName $OptionsFile $SafetyFile
        cd $BaseDir
    fi

    t=08:00:00
    m=100 # in MB, in practice uses up to 85MB of RAM 

    for Mass in $ListM; do
        for X0 in $ListX; do
            for Z0 in $ListZ; do
                submit "--mem=$m --time=$t" MpBranch3.sh $Mass $Mass $X0 $X0 $Z0 $Z0 $RangeO
            done
        done
    done
fi


#======================
# Task RedoSeq
#======================
if [ $task == RedoSeq ]; then
    submit "--time=71:50:00" RecomputeSequencies.sh
fi


#======================
# Task RedoFreq
#======================
if [ $task == RedoFreq ]; then
    t=71:50:00
    m=90 # in MB, in practice uses up to 75MB of RAM
    submit "--mem=$m --time=$t" RecomputeFrequencies.sh
fi


#======================
# Task GetTracks
#======================
if [ $task == MpGetTracks ]; then
    t=06:00:00
    m=100 # in MB

    for Mass in $ListM; do
        for X0 in $ListX; do
            for Z0 in $ListZ; do
                submit "--mem=$m --time=$t" MpBuildTrackFolder.sh $Mass $Mass $X0 $X0 $Z0 $Z0 $RangeO
            done
        done
    done
fi


echo
echo "-> $task: $cnt jobs (DryRun=$DryRun)"
