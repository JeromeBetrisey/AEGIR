#!/bin/bash

#=======================================
# Credits and explanations
#=======================================
# @ Jérôme Bétrisey (14 march 2022)

# This code cleans the backup folder generated each time using GRID.sh. It looks for folder that have only the Options and Safety
# files inside, what is the results of interrupting GRID.sh before its end.
# Run this code first with line 46 commented to make sure that you will delete the correct files.


#=======================================
# Customable options
#=======================================
source config.sh


#=======================================
# Main program
#=======================================
# access DiagFolder
if ! cd $path/$DiagFolder; then
    exit 1
fi

for folder in `ls`; do
    if [ $folder = current ] || [ ! -d $folder ]; then
        continue
    fi

    removable=false
    cd $folder
    cnt=$(ls | wc -l)
    if [ $cnt -lt 2 ]; then
        removable=true
    elif [ $cnt = 2 ]; then
        A=(`ls`)
        if ([ ${A[0]} = Options ]) && ([ ${A[1]} = Safety ]); then
            removable=true
        fi
    fi
    cd ../
    if [ $removable = true ]; then
        echo "$folder removable." 
        #rm -r $folder
    fi
done

# purely cosmetic
echo ' '                
