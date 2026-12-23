#!/bin/bash

#=======================================
# Credits and explanations
#=======================================
# @ Jérôme Bétrisey (14 March 2022)

# This code is designed to be stored and run in the home directory. The code is thought to be run in the correct order, branch 1,2 and 3. It may fail if the previous branch was not run and the detected problems not corrected. All the python script are written in python3 (and where tested in python3.7). This bash script will create of diagnostic folder. In this folder, you will have a current directory with your lastest checks and dated backup directories of your previous tests.
# 
# Branch 1: call with ./GRID.sh 1
# Associated python script: CheckEndMS.py
# This branch tests if the sequences ended correctely. The test routine is programmed to read the cles log file, but can be adapted for other evolutionary codes. It outputs a text file with model name and the error provided by cles.
#
# Branch 2: call with ./GRID.sh 2
# Associated python script: GetMissingFreqFiles.py
# This branch tests if the .freq file were computed correctely. It outputs a first summary text file where you have in the first column the model name and in the second the problem indicator. Following errors are possible, where AIMSG is the directory hosting the files with the frequencies: missing AIMSG (1), empty AIMSG (2), unwanted extension in AIMSG (3), empty freq (4), mismatch between the number of models and the number of frequencies files (5). If the error (5) is detected, the script GetMissingFreqFiles.py will be called to find which frequencies files were forgotten. Then, it will write a file that you can feed to RecomputeFrequencies.sh to compute these files rapidely. This error (5) was observed in the past on a cluster that skipped for an unknown reason some jobs of a serial chain. This is a calculator problem and not linked with the quality of the models. Thus, the frequencies files can be computed directely without checking the corresponding models.
#
# Branch 3: call with ./GRID.sh 3
# Associated python scripts: CheckModeID.py and AutoCorrFreq.py
# This branch tests if the mode identification is correct. The python scripts were designed to analysed the LOSC outputs but can be adapted for other frequencies codes. The first script CheckModeID.py checks the identification. The python script itself is very fast (<1ms for ~ 100 lines in the file), but the bash call is not (~140ms). Hence, this branch can take some hours depending on the number of files to check. It will produce a summary file with the frequencies file name in the first column and the error flag in the second. Following cases are possible: the python routine could not import correctely the data [unreadable], the problematic l are given [l0,l1,...], a safety check (that should not occur) if AIMSG is missing [skipped]. Then, AutoCorrFreq.py checks what kind of error occured. It was noticed that LOSC failed the identification for n<8 at the end of the main sequence for the last model. In this case, an automatic correction is possible. For the other cases, it is recommended to recompute the frequencies. Two textes files will be created, one with the data of the files that need a manual check and one with the ones automatically corrected. Note the the frequencies files that are automatically corrected are have a backup copy (before the correction) in the current/backup folder.
#
# Branch 4: call with ./GRID.sh 4
# Associated python scripts: GridPonderation.py and Utilities.py
# This branch produces statistics about the grid. It will return in a text file the number of sequences, the number of models, the number of models already computed and the significative jumps within the grid. You should be careful with these jumps as it indicates that there, the number of models differs significanlty and that you may have a bias in the ponderation. By defaut, the tolerence factor is 1.2, but it can be modified in config.sh (JumpTol). This branch will also produces a plot to show visually the ponderation within the grid.
#
# Branch 5: call with ./GRID.sh 5
# This branch verifies that the summary files for AIMS are complete.


#=======================================
# Customable options
#=======================================
source config.sh



#===========================================
# Main program
#===========================================
GrIDVersion=3.2
echo " "
echo "%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%"
echo "%%%%            GRid Issues Detector            %%%%"
echo "%%%%            Version $GrIDVersion                     %%%%"
echo "%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%"
echo " "
echo " "
echo "--- Checking $Star"
echo " "

# access the host directory
go_to_grid


#========================
# Setup
#========================

# get branch number
branch=$1
if [[ $# -eq 0 ]] ; then
    echo '*** Error: you forgot the branch number ***'
    exit 1
fi

# warning
if ([ $All == true ] && [ $branch = 3 ]); then
    echo 'Warning: All=true is not supported for this branch for computational time reasons. Please use All=false and specify the boundaries or use the simplified version for the multiprocessing MpBranch3.sh.'
    exit 1
fi 

# counters
cnt_checked=0                 # Number of sequences checked
cnt_failed_sequence=0         # Number of failed sequences
cnt_missing_AIMSG=0           # Number of missing folders containing the frequencies
cnt_empty_AIMSG=0             # Number of folders containing the frequencies that are empty
cnt_unwanted_extension=0      # Number of unwanted extension in the folders containing the frequencies
cnt_mismatch=0                # Number of mismatch between the models and frequency files
cnt_empty_freq=0              # Number of frequency files that are empty
cnt_failed_ID=0               # Number of failed frequency identification
cnt_failed_ID_man=0           # Number of frequency files that need to be carefully recomputed
cnt_failed_ID_auto=0          # Number of freqency files that were automatically corrected
cnt_failed_summary=0          # Number of summary files that do not match the number of .dat

# default values
BackupDir=backup                                       # Name of the backup folder for the automatic correction of the frequencies files
OptionsFile=Options                                    # Name of the file with the check options
SafetyFile=Safety                                      # Name of the file that with the check if the code ran until the end
# Grid extrema, used if All=false. NO blanck spaces!
if [ $FourParams = true ]; then
    CustomExtrema="[$Mmin,$Mmax,$Xmin,$Xmax,$Zmin,$Zmax,$Omin,$Omax]"
else
    CustomExtrema="[$Mmin,$Mmax,$Xmin,$Xmax,$Zmin,$Zmax]"
fi
# Minimal Z of the grid, to have nicer terminal output
if ([ $All == true ] && [ $branch != 3 ]); then        
    MinVarCos=$(python3 $root/Utilities.py $FreeParam 4 $Steps 'Z')
    if [[ $MinVarCos == *"Error"* ]]; then
        echo "*** Error: unable to identify the minimal value of Z"
        exit 2
    fi
else
    MinVarCos=$Zmin
fi

#========================
# Create diag. files
#========================

# create diagnostic folder
if [[ ! -d "$DiagFolder" ]]; then
    mkdir $DiagFolder
fi

# go in diagnostic folder
cd $DiagFolder

# create dated folder to keep trace of the diagnostics
DateDir=$(date +'%d.%m.%Y-%H:%M:%S')
mkdir $DateDir
cd $DateDir
BaseDateDir=$(pwd)
cd ../

# create current directory with the latest diagnostic files
if [[ ! -d "current" ]]; then
    mkdir current
fi    
cd current
BaseDir=$(pwd)

# create options file
if [[ -f "$OptionsFile" ]]; then
    rm $OptionsFile
    touch $OptionsFile
else
    touch $OptionsFile
fi
echo "#============================================" >> $OptionsFile
echo "# Main options" >> $OptionsFile
echo "#============================================" >> $OptionsFile
echo " " >> $OptionsFile
echo "Star:  $Star" >> $OptionsFile
echo "path:  $path" >> $OptionsFile
echo "root:  $root" >> $OptionsFile
echo "All :  $All " >> $OptionsFile
if [ $All == true ]; then
    echo "Min/Max:  see $GridPonderationFile" >> $OptionsFile
else
    echo "Mmin:  $Mmin" >> $OptionsFile
    echo "Mmax:  $Mmax" >> $OptionsFile
    echo "Xmin:  $Xmin" >> $OptionsFile
    echo "Xmax:  $Xmax" >> $OptionsFile
    echo "Zmin:  $Zmin" >> $OptionsFile
    echo "Zmax:  $Zmax" >> $OptionsFile
fi
echo " " >> $OptionsFile
echo "#============================================" >> $OptionsFile
echo "# Minor options" >> $OptionsFile
echo "#============================================" >> $OptionsFile
echo " " >> $OptionsFile
echo "ExtModels:               $ExtModels" >> $OptionsFile
echo "ExtFrequencies:          $ExtFrequencies" >> $OptionsFile
echo "CutOffFreqFile:          $CutOffFreqFile" >> $OptionsFile
echo "EndSeqFileName:          $EndSeqFileName" >> $OptionsFile
echo "SummaryFileName:         $SummaryFileName" >> $OptionsFile
echo "MissingFreq:             $MissingFreq" >> $OptionsFile
echo "FailedIDFileName:        $FailedIDFileName" >> $OptionsFile
echo "ToCheckManuallyFile:     $ToCheckManuallyFile" >> $OptionsFile
echo "AutomaticCorrectionFile: $AutomaticCorrectionFile" >> $OptionsFile
echo "GridPonderationFile:     $GridPonderationFile" >> $OptionsFile
echo "GridIndexFile:           $GridIndexFile" >> $OptionsFile
echo "UseIndex:                $UseIndex" >> $OptionsFile
echo "FailedSummaryFile:       $FailedSummaryFile" >> $OptionsFile
cp $OptionsFile $BaseDateDir/$OptionsFile

# create safety file
if [[ -f "$SafetyFile" ]]; then
    rm $SafetyFile
    touch $SafetyFile
else
    touch $SafetyFile
fi

# create diagnostic files
if [ $branch = 1 ]; then
    if [[ ! -f "$EndSeqFileName" ]]; then
        touch $EndSeqFileName 
    else
        rm $EndSeqFileName
        touch $EndSeqFileName
    fi
elif [ $branch = 2 ]; then
    if [[ ! -f "$SummaryFileName" ]]; then
        touch $SummaryFileName $MissingFreq
    else
        rm $SummaryFileName $MissingFreq
        touch $SummaryFileName $MissingFreq
    fi

    # write header of summary file
    echo "#============================================" >> $SummaryFileName
    echo "# Problem ID: missing AIMSG (1); empty AIMSG (2); unwanted extension (3);" >> $SummaryFileName 
    echo "#             empty freq (4); mismatch (5)" >> $SummaryFileName 
    echo "# Occurence:  single problem (s); multiple problems (m)" >> $SummaryFileName
    echo "#============================================" >> $SummaryFileName
    echo "# ModelName ProblemID Occurence" >> $SummaryFileName
    echo "#============================================" >> $SummaryFileName
elif [ $branch = 3 ]; then
    if [[ ! -f "$FailedIDFileName" ]]; then
        touch $FailedIDFileName $ToCheckManuallyFile $AutomaticCorrectionFile
    else
        rm $FailedIDFileName $ToCheckManuallyFile $AutomaticCorrectionFile
        touch $FailedIDFileName $ToCheckManuallyFile $AutomaticCorrectionFile
    fi
    if [[ ! -d "$BackupDir" ]]; then
        mkdir $BackupDir
    else
        rm -rf $BackupDir/*
    fi
elif [ $branch = 4 ]; then
    rm -f $GridPonderationFile
    touch $GridPonderationFile
elif [ $branch = 5 ]; then
    if [[ ! -f "$FailedSummaryFile" ]]; then
        touch $FailedSummaryFile
    else
        rm -f $FailedSummaryFile
        touch $FailedSummaryFile
    fi
else
    echo "*** Error: Unrecognized branch number ***"
    cd --
    exit 3
fi

# exit diagnostic folder
cd ../
cd ../


# exit if no sequence was checked, to avoid reporting that everything is alright
function exit_if_nothing_checked {
    if [ $cnt_checked = 0 ]; then
        echo " "
        echo "*** Error: no sequence found in the specified range. Check config.sh ***"
        exit 4
    fi
}


#========================
# Sequence check
#========================
function core1 {
    let cnt_checked=cnt_checked+1
    if [ "$Z" = "$MinVarCos" ]; then
        echo " "
        echo "${model%.Z*}"
        echo "--------------------------------------------"
    fi

    # go into subdirectory
    cd $model

    # call python3 script that checks if the sequence has converged or has reached the end of the MS
    python3 $root/CheckEndMS.py $model >> $BaseDir/$EndSeqFileName
    echo -n '.'

    # exit subdirectory
    cd ../
}

function core1_4params {
    let cnt_checked=cnt_checked+1
    if ([ "$Z" = "$MinVarCos" ]) && ([ "$O" = "$Omin" ]) ; then
        echo " "
        echo "${model%.Z*}"
        echo "--------------------------------------------"
    fi

    # go into subdirectory
    cd $model

    # call python3 script that checks if the sequence has converged or has reached the end of the MS
    python3 $root/CheckEndMS.py $model >> $BaseDir/$EndSeqFileName
    echo -n '.'

    # exit subdirectory
    cd ../
}

if [ $branch = 1 ]; then
    echo '-- Checking sequences'

    # iteration over the subdirectories
    if [ $All == true ]; then
        for model in `ls -d M$2*X*`; do
            core1
        done
    else
        if [ $FourParams = true ]; then
            for model in `ls -d M$2*X*`; do
                core4params core1_4params
            done
        else
            for model in `ls -d M$2*X*`; do
                core3params core1
            done
        fi
    fi
    
    exit_if_nothing_checked

    # get number of problems
    DiagnosticFile=$BaseDir/$EndSeqFileName
    while IFS= read -r line; do
        let cnt_failed_sequence=cnt_failed_sequence+1
    done < "$DiagnosticFile"

    # copy diagnostic file in dated folder
    cp -f $DiagnosticFile $BaseDateDir/$EndSeqFileName

    # output summary of the problems detected
    echo " "
    echo " "
    echo "--- Summary"
    echo "Number of failed sequences: $cnt_failed_sequence"
    echo " "
    if [ "$cnt_failed_sequence" = 0 ]; then
        echo "-> Everything is alright !"
    else
        echo "-> Still work to do ..."
    fi
fi


#========================
# Freqfiles check
#========================
function core2 {
    let cnt_checked=cnt_checked+1
    # cosmetic
    if ([ "$Z" = "$MinVarCos" ]) && ([ "$O" = "$Omin" ]) ; then
        echo " "
        echo "${model%.Z*}"
        echo "--------------------------------------------"
    fi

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
        let cnt_missing_AIMSG=cnt_missing_AIMSG+1
        python3 $root/GetMissingFreqFiles.py $model 1 $ExtModels $ExtFrequencies >> $BaseDir/$MissingFreq
        echo " "
        echo "***$DIR is missing in $model"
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
                    let cnt_unwanted_extension=cnt_unwanted_extension+1
                    let tmp_cnt_unwanted_extension=tmp_cnt_unwanted_extension+1
                    echo " "
                    echo "***Unwanted extension in $DIR : $ext"
                fi
            done
        
            # check the size of the .freq file and compute the number of .freq files
            cnt_freq=0
            for z in `ls -d *.$ExtFrequencies`; do
                let cnt_freq=cnt_freq+1
                FileSizeBytes=$(($(wc -c < "$z")))
                if [ "$FileSizeBytes" -lt "$CutOffFreqFile" ]; then
                    let cnt_empty_freq=cnt_empty_freq+1
                    let tmp_cnt_empty_freq=tmp_cnt_empty_freq+1
                    tmp_empty_freq=${z##*-}
                    nb_empty_freq=${tmp_empty_freq%.*}
                    if [ ${nb_empty_freq:0:1} -eq 0 ]; then
                        nb_empty_freq=${nb_empty_freq:1}
                    fi
                    echo "$model $nb_empty_freq $nb_empty_freq" >> $BaseDir/$MissingFreq
                    echo " "
                    echo "$z  $FileSizeBytes Bytes" 
                fi
            done

            # check that the number of .dat files matches the one of .freq files
            if [ $cnt_dat -ne $cnt_freq ]; then
                let cnt_mismatch=cnt_mismatch+1
                echo " "
                echo "*** Number of .dat and .freq files does not match for $model"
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

            #cosmetic
            echo -n "."

            # exit host directory for the .freq files
            cd ../

        # AIMSG is empty
        else
            let cnt_empty_AIMSG=cnt_empty_AIMSG+1

            # call python script for fast .freq recomputation
            cd $DIR
            python3 $root/GetMissingFreqFiles.py $model 2 $ExtModels $ExtFrequencies >> $BaseDir/$MissingFreq
            cd ../

            # write in diagnostic text file
            echo " "
            echo "***$DIR is empty in $model"
            echo "$model 2 s" >> $BaseDir/$SummaryFileName
        fi
    # fi that ends the if else boucle that checks if AIMSG exists  
    fi

    # exit subdirectory
    cd ../
}

if [ $branch = 2 ]; then
    echo '-- Checking freqfiles'

    # iteration over the subdirectories
    if [ $All == true ]; then
        for model in `ls -d M$2*X*`; do
            core2
        done
    else
        if [ $FourParams = true ]; then
            for model in `ls -d M$2*X*`; do
                core4params core2
            done
        else
            for model in `ls -d M$2*X*`; do
                core3params core2
            done
        fi
    fi
    
    exit_if_nothing_checked

    # copy diagnostic files in dated folder
    cp -f $BaseDir/$SummaryFileName $BaseDateDir/$SummaryFileName
    cp -f $BaseDir/$MissingFreq $BaseDateDir/$MissingFreq
    
    # Summary of the problems detected
    total=$((cnt_missing_AIMSG+cnt_empty_AIMSG+cnt_unwanted_extension+cnt_mismatch+cnt_empty_freq))
    echo " "
    echo " "
    echo "--- Summary"
    echo "Number of missing AIMSG:        $cnt_missing_AIMSG"
    echo "Number of empty AIMSG:          $cnt_empty_AIMSG"
    echo "Number of unwanted extensions:  $cnt_unwanted_extension"
    echo "Number of mismatch:             $cnt_mismatch"
    echo "Number of empty .freq files:    $cnt_empty_freq"
    echo " "
    echo "Total number of problems:       $total"
    echo " "
    if [ "$total" = 0 ]; then
        echo "-> Everything is alright !"
    else
        echo "-> Still work to do ..."
    fi
fi


#========================
# Freqfiles check
#========================
function core3 {
    let cnt_checked=cnt_checked+1
    # go into subdirectory
    cd $model

    # cosmetic
    echo " "
    echo $model
    echo "-------------------------------" 

    # sanity check    
    if [[ ! -d "$DIR" ]]; then # AIMSG is missing
        echo "skipped"
        echo "$model [skipped]" >> $BaseDir/$FailedIDFileName
        cd ../
        return
    fi
    cd $DIR

    # check mode identification
    for z in `ls -d *.$ExtFrequencies`; do
        python3 $root/CheckModeID.py $z $lmax >> $BaseDir/$FailedIDFileName
        echo -n "."
    done
    echo " "

    # exit subdirectory
    cd ../../
}

if [ $branch = 3 ]; then
    echo "-- Checking mode identification"

    # iteration over the subdirectories
    if [ $FourParams = true ]; then
        for model in `ls -d M$2*X*`; do
            core4params core3
        done
    else
        for model in `ls -d M$2*X*`; do
            core3params core3
        done
    fi

    exit_if_nothing_checked

    # get number of problems, sort them and correct automatically if case allowed
    DiagnosticFile=$BaseDir/$FailedIDFileName
    while IFS= read -r line; do
        # skip commentaries beginning with the symbol "#"; should not occur
        [[ "$line" =~ ^#.*$ ]] && continue
    
        # skip blank lines; should not occur
        [[ -z "$line" ]] && continue
        
        # count problems
        let cnt_failed_ID=cnt_failed_ID+1

        # sort problems and automatic correction if allowed case
        array=($line)
        FreqFile=${array[0]}
        ProblemType=${array[1]}
        if [ "$ProblemType" = "[1]" ]; then
            # get model name
            model=${FreqFile%-atm*}

            # backup file before any modification
            cp -f $model/$DIR/${FreqFile}.$ExtFrequencies $BaseDir/$BackupDir

            # automatically correct freqfile if allowed case
            cd $model/$DIR
            Modified=$(python3 $root/AutoCorrFreq.py $FreqFile $ExtFrequencies $AutoCorrNmax $AutoCorrNbModels)
            if [ "$Modified" = True ]; then
                let cnt_failed_ID_auto=cnt_failed_ID_auto+1
                echo $line >> $BaseDir/$AutomaticCorrectionFile             
            else
                let cnt_failed_ID_man=cnt_failed_ID_man+1
                rm -f $BaseDir/$BackupDir/${FreqFile}.$ExtFrequencies # remove this files from backup since no correction was done
                echo $line >> $BaseDir/$ToCheckManuallyFile
            fi
            
            # exit directory
            cd ../
            cd ../
        else
            let cnt_failed_ID_man=cnt_failed_ID_man+1
            echo $line >> $BaseDir/$ToCheckManuallyFile
        fi
    done < "$DiagnosticFile"

    # copy diagnostic file in dated folder
    cp -f $BaseDir/$FailedIDFileName $BaseDateDir/$FailedIDFileName
    cp -f $BaseDir/$ToCheckManuallyFile $BaseDateDir/$ToCheckManuallyFile
    cp -f $BaseDir/$AutomaticCorrectionFile $BaseDateDir/$AutomaticCorrectionFile
    cp -r $BaseDir/$BackupDir $BaseDateDir

    # output summary of the problems detected
    echo " "
    echo " "
    echo "--- Summary"
    echo "Number of failed indentifications: $cnt_failed_ID"
    echo "Automatically corrected:           $cnt_failed_ID_auto"
    echo " "
    echo "Remaining:                         $cnt_failed_ID_man"
    echo " "
    if [ "$cnt_failed_ID_man" = 0 ]; then
        echo "-> Everything is alright !"
    else
        echo "-> Still work to do ..."
    fi
fi


#========================
# Grid ponderation
#========================
if [ $branch = 4 ]; then
    echo "-- Investigating grid ponderation"
    echo " "  

    # get grid steps and extrema
    if [ $All == true ]; then
        Coord=$(python3 $root/Utilities.py $FreeParam 1 $Steps)
    else        
        Coord=$(python3 $root/Utilities.py $FreeParam 2 $Steps $CustomExtrema)
    fi

    # go in current directory
    cd $DiagFolder/current

    # sanity check
    flag_branch4=false
    if [[ $Coord == *"Error"* ]]; then
        flag_branch4=true
    # call python script for the plot and text file generation 
    elif ! python3 $root/GridPonderation.py 1 $path $DIR $DiagFolder $GridIndexFile $GridPonderationFile $CountModes $UseIndex $ExtModels $ExtFrequencies $JumpTol $FreeParam $(set -f; printf "%s" $Coord); then
        flag_branch4=true
    fi

    if [ $flag_branch4 = true ]; then
        echo " "
        echo "*** Error: the statistics about the grid could not be computed ***"
    else
        # copy diagnostic file in dated folder
        cp -f $GridIndexFile $BaseDateDir/$GridIndexFile
        cp -f $BaseDir/$GridPonderationFile $BaseDateDir/$GridPonderationFile
        cp -f $BaseDir/GridPonderation.png $BaseDateDir/GridPonderation.png 

        # summary for the terminal
        echo " "
        echo "-> Plot generated"
        echo "-> Summary file generated"
    fi  
fi


#========================
# AIMS Summaries check
#========================
function core5 {
    let cnt_checked=cnt_checked+1
    cd $model

    # cosmetic
    if [ "$Z" = "$MinVarCos" ]; then
        echo ' '
        echo "${model%.Z*}"
        echo "--------------------------------------------"
    fi

    # check that the number of .dat matches the number of lines in the AIMS summary
    nb_dat=$(list_models | wc -l)
    nb_sum=0 # if the summary is missing
    if [[ -f "$path/$DirTracks/${model}-sum.txt" ]]; then
        nb_sum=$(($(wc -l < $path/$DirTracks/${model}-sum.txt)))
    fi
    if [ $(($nb_dat+3)) != $nb_sum ]; then
        let cnt_failed_summary=cnt_failed_summary+1
        echo ' '
        echo $model $(($nb_dat+3)) $nb_sum
        echo "$model $(($nb_dat+3)) $nb_sum" >> $BaseDir/$FailedSummaryFile
        else
            echo -n '.'
        fi

    cd ../  
}

if [ $branch = 5 ]; then
    echo "-- Investigating AIMS summaries"
    
    # iteration over the subdirectories
    if [ $All == true ]; then
        for model in `ls -d M$2*X*`; do
            core5
        done
    else
        if [ $FourParams = true ]; then
            for model in `ls -d M$2*X*`; do
                core4params core5
            done
        else
            for model in `ls -d M$2*X*`; do
                core3params core5
            done
        fi
    fi

    exit_if_nothing_checked

    # copy diagnostic file in dated folder
    cp -f $BaseDir/$FailedSummaryFile $BaseDateDir/$FailedSummaryFile

    # output summary of the problems detected
    echo " "
    echo " "
    echo "--- Summary"
    echo "Number of failed summaries: $cnt_failed_summary"
    echo " "
    if [ "$cnt_failed_summary" = 0 ]; then
        echo "-> Everything is alright !"
    else
        echo "-> Still work to do ..."
    fi
fi

#========================
# Safety check
#========================
if [ $branch = 1 ]; then
    if [ $cnt_failed_sequence = 0 ]; then
        echo "Branch 1: no problem detected in the grid" >> $BaseDir/$SafetyFile
    else
        echo "Branch 1: some problems detected in the grid" >> $BaseDir/$SafetyFile
    fi
elif [ $branch = 2 ]; then
    if [ $total = 0 ]; then
        echo "Branch 2: no problem detected in the grid" >> $BaseDir/$SafetyFile
    else
        echo "Branch 2: some problems detected in the grid" >> $BaseDir/$SafetyFile
    fi
elif [ $branch = 3 ]; then
    if [ $cnt_failed_ID = 0 ]; then
        echo "Branch 3: no problem detected in the grid" >> $BaseDir/$SafetyFile
    else
        echo "Branch 3: some problems detected in the grid" >> $BaseDir/$SafetyFile
    fi
elif [ $branch = 4 ]; then
    if [ $flag_branch4 == true ]; then
        echo "Branch 4: Something went wrong with Utilities.py or GridPonderation.py" >> $BaseDir/$SafetyFile
    else
        echo "Branch 4: normal execution" >> $BaseDir/$SafetyFile
    fi
elif [ $branch = 5 ]; then
    if [ $cnt_failed_summary = 0 ]; then
        echo "Branch 5: no problem detected with the AIMS summaries" >> $BaseDir/$SafetyFile
    else
        echo "Branch 5: some problems detected with the AIMS summaries" >> $BaseDir/$SafetyFile
    fi
else
    echo "Wrong branch number" # should not occur
fi
cp $BaseDir/$SafetyFile $BaseDateDir/$SafetyFile
