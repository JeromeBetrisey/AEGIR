#!/bin/bash

#=======================================
# Credits and explanations
#=======================================
# @ Jérôme Bétrisey (14 march 2022)

# Configuration file of AEGIR.
# All the bash scripts read this file. The parameters of the CLES sequences (physics) are at the beginning of MpGenerateGrid.sh, and the
# options of the jobs (time, memory, partition) at the beginning of the tasks of RunSbatch.sh.


#=======================================
# Customable options
#=======================================
Star=MyStar                        # Name of the star (needed in addition to the path)
path=/path/to/grids/$Star/         # Path to the grid storage place; /!\ must end with /
LtStorageDir=None                  # Path to the long term storage place of the PMS; /!\ Put None to keep the PMS
                                   # in the folder of the sequence
AimsFolder=$HOME/AIMS              # AIMS folder storage place
ListFileName=List_MyStar           # name of the list file for AIMS; /!\ must be the SAME as in generateList.f95 (recompile!)
root=$(pwd -P)                     # Localisation of the python3 scripts
lmax=2                             # maximal spherical degree
isolate_PMS=true                   # If true, isolate the PMS in a dedicated folder
compress_PMS=true                  # If true, compress the PMS folder
All=false                          # If true, runs branches 1,2 and 4 for all the models in the $Star folder. 
                                   # If false, specifiy the range right below. For a fast branch 3, please 
                                   # use/adapt the pseudo-multiprocessing with RunSbatch.sh & MpBranch3.sh.
Mmin=1.10                          # Minimal mass step to check (included)
Mmax=1.66                          # Maximal mass step to check (included)
Xmin=0.68                          # Minimal X step to check (included)
Xmax=0.74                          # Maximal X step to check (included)
Zmin=0.005                         # Minimal Z step to check (included)
Zmax=0.030                         # Maximal Z step to check (included)
Omin=0.00                          # Minimal Ov step (included); /!\ Put None if no fourth free parameter
Omax=0.20                          # Maximal Ov step (included); /!\ Put None if no fourth free parameter
Mstep=0.02                         # Mass step of the grid
Xstep=0.01                         # X step of the grid
Zstep=0.001                        # Z step of the grid
Ostep=0.05                         # Ov step of the grid (not used if no fourth free parameter)
ExtModels=dat                      # Extension of the model files
ExtFrequencies=freq                # Extension of the frequencies files
CutOffFreqFile=1000                # If smaller size in bytes of the .freq, it is considered as empty.
                                   # Check that and adapt if necessary (NB: 1000 Bytes ~ 12 lines)
ModifCmd=false                     # If true, RecomputeSequencies.sh replaces CmdOld by CmdNew in the cmd file. NO BLANK SPACES.
CmdOld=MaxAge=10d9                 # Pattern to replace in the cmd file
CmdNew=MaxAge=50d9                 # New pattern
AutoCorrNmax=8                     # Branch 3: automatic correction of the l=1 modes only if all the problems are at n < AutoCorrNmax
AutoCorrNbModels=4                 # Branch 3: automatic correction only for the AutoCorrNbModels last models of the sequence
JumpTol=1.2                        # Branch 4: tolerance factor for the detection of the significative jumps
CountModes=false                   # If you want to count the modes (very slow)
UseIndex=false                     # If true, the branch 4 does not count again the sequences that are already complete in 
                                   # $GridIndexFile. If false, everything is counted again and the index is rebuilt. Put 
                                   # false if you recomputed or deleted some sequences.

DIR=AIMSG                                  # Folder with the frequencies files, in the folder of each sequence
DiagFolder=GridDiagnostic                  # Folder with the diagnostic files, in the grid folder
DirTracks=Tracks                           # Folder with the summary files for AIMS, in the grid folder
EndSeqFileName=failed_sequences.txt        # Summary file of the branch 1
SummaryFileName=checkSumOsc42-sum.txt      # Summary file of the branch 2
MissingFreq=missing_freqfiles.txt          # Input file for RecomputeFrequencies.sh
FailedIDFileName=failedID-sum.txt          # Summary file of the branch 3
ToCheckManuallyFile=failedID-man.txt       # Freqfiles to check manually
AutomaticCorrectionFile=failedID-auto.txt  # Freqfiles automatically corrected
GridPonderationFile=grid_ponderation.txt   # Summary file of the branch 4
GridIndexFile=grid_index.csv               # Index of the branch 4 (number of models, freqfiles and modes per sequence)
FailedSummaryFile=failed_summaries.txt     # Summary file of the branch 5



#========================
# Free Parameters
#========================
if ([[ $Omin = None ]] || [[ $Omax = None ]]); then
    FourParams=false
    FreeParam='[M,X,Z]'            # NO BLANK SPACES
    Steps="[$Mstep,$Xstep,$Zstep]"
else
    FourParams=true
    FreeParam='[M,X,Z,Ov]'
    Steps="[$Mstep,$Xstep,$Zstep,$Ostep]"
fi

function core3params {
    # get mass from file name
    tmp=${model%.X*}
    M=${tmp:1}

    # get X from file name
    tmp2=${model%.Z*}
    X=${tmp2:7}

    # get Z from file name
    tmp3=${model#*Z}
    Z=${tmp3:0:5}
   
    if ([[ $M = $Mmin ]] || [[ $M > $Mmin ]]) && ([[ $M = $Mmax ]] || [[ $M < $Mmax ]]); then
        if ([[ $X = $Xmin ]] || [[ $X > $Xmin ]]) && ([[ $X = $Xmax ]] || [[ $X < $Xmax ]]); then
            if ([[ $Z = $Zmin ]] || [[ $Z > $Zmin ]]) && ([[ $Z = $Zmax ]] || [[ $Z < $Zmax ]]); then
                $1
            fi
        fi
    fi    
}

function core4params {
    # get mass from file name
    tmp=${model%.X*}
    M=${tmp:1}

    # get X from file name
    tmp2=${model%.Z*}
    X=${tmp2:7}

    # get Z from file name
    tmp3=${model#*Z}
    Z=${tmp3:0:5}

    # get Ov from file name
    tmp4=${model#*Ov}
    O=${tmp4:0:4}
 
    if ([[ $M = $Mmin ]] || [[ $M > $Mmin ]]) && ([[ $M = $Mmax ]] || [[ $M < $Mmax ]]); then
        if ([[ $X = $Xmin ]] || [[ $X > $Xmin ]]) && ([[ $X = $Xmax ]] || [[ $X < $Xmax ]]); then
            if ([[ $Z = $Zmin ]] || [[ $Z > $Zmin ]]) && ([[ $Z = $Zmax ]] || [[ $Z < $Zmax ]]); then
                if ([[ $O = $Omin ]] || [[ $O > $Omin ]]) && ([[ $O = $Omax ]] || [[ $O < $Omax ]]); then
                    $1
                fi
            fi
        fi
    fi    
}


#========================
# Common routines
#========================
# go in the grid folder and check that there are sequences inside
function go_to_grid {
    if ! cd $path 2>/dev/null; then
        echo "*** Error: the grid folder path=$path does not exist. Check config.sh ***"
        exit 1
    fi
    if ! ls -d M*X* > /dev/null 2>&1; then
        echo "*** Error: no sequence found in path=$path ***"
        exit 1
    fi
}

# list of values: grid_values min step max. LC_ALL=C to have a decimal point whatever the language of the system
function grid_values {
    LC_ALL=C seq -w $1 $2 $3
}

# list the models of the current folder (excluding the atm files, created temporarily by GetFrequencies.sh)
function list_models {
    ls | grep "\.$ExtModels$" | grep -v -e "-atm-"
}

# isolate the PMS of $SeqName (in its folder), compress it and move it in the long term storage place
function store_PMS {
    if [ $isolate_PMS != true ]; then
        return
    fi
    if ! python3 $root/IsolatePMS.py $SeqName $ExtModels; then
        echo "*** Error: unable to isolate the PMS of $SeqName ***"
        rmdir PMS_models 2>/dev/null
        return
    fi
    PMS=PMS_models
    if [ $compress_PMS = true ]; then
        echo
        echo '-- Compressing PMS'
        if tar -czf PMS_models.tar.gz PMS_models; then
            rm -r PMS_models
            PMS=PMS_models.tar.gz
        else
            echo "*** Error: compression failed, PMS_models kept in $SeqName ***"
            rm -f PMS_models.tar.gz
            return
        fi
    fi
    if ([ $LtStorageDir != None ]) && ([ $LtStorageDir != none ]); then
        echo '-- Moving PMS to ltstorage'
        if cp -rf $PMS $LtStorageDir/${SeqName}_${PMS}; then
            rm -r $PMS
        else
            echo "*** Error: copy to $LtStorageDir failed, $PMS kept in $SeqName ***"
        fi
    fi
}
