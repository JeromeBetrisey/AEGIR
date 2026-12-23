#!/bin/bash

#==================================
# Credits and explanations
#==================================
# @ Jérôme Bétrisey (14 March 2021)

# This code launches an evolutionary sequence with the CLES commands (Scuflaire et al. 2008). Once a sequence ends, a summary file is
# generated, the PMS is isolated in a dedicated folder to can be compress and move to another storage place. Run the code a first time
# with lines 136 or 148 (4 params or 3 params mode) commented to make sure that the files that will be generated are the correct ones.


#==================================
# Customable options
#==================================
# The path of the grid, the steps of the free parameters and the options for the PMS are in config.sh
source config.sh

# cmd parameters
ClesVersion=19.2.2
AlphaConv=0.20515364473624782E+01       
AlphaOver=0.0d0       # this variable is overwritten if the four parameters (i.e. M, X0, Z0, Overshooting) branch is used   
#AlphaUnder=0.0d0         
GradOver=rad             
GradUnder=rad                            
Atmos=atmos.val.free.opal.agss09
EOS=eos.free.agss09      
Opac=opac.opal.agss09 
Metal=metal.agss09       
Diff=5  
#PartIon=1                 
Dturb=0                 
Nexpo=-0.5               
Dct=-10                  
Env=1                                            
MaxAge=50d9          
#ConvTh=0
MixSurf=1
FirstModel=0


#==================================
# Routines
#==================================

# Before calling hc, following variables must be defined:
# ClesVersion : CLES version to use
# path        : the folder in that will host the subfolder with the evolutionary sequences (in config.sh)
# SeqName     : the name of the evolutionary sequence
# cmd params  : all the command parameters that will be writen in the *-haya.cmd and *-cles.cmd files

function hc {
    # create the subdirectory for the sequence
    BaseDir=$(pwd)
    mkdir -p $path/$SeqName
    cd $path/$SeqName

    # select the cles version
    rm -f cles-version
    select-cles $ClesVersion

    # create the .cmd file for the sequence and output it in the terminal
    CmdFile=${SeqName}.cmd
    echo $CmdFile
    rm -f $CmdFile # to avoid conflicts if the code is (re-)run on an existing grid
    touch $CmdFile

    for param in Mass X Z AlphaConv MaxAge PartIon Diff \
		 Dturb Nexpo Dct Env ConvCrit ConvTh AlphaOver AlphaOverHe AlphaUnder \
	         GradOver GradSemi GradUnder EOS Atmos Opac Metal MixSurf \
                 GridFactor TimeStepFactor FirstModel LastModel; do
        eval val=\$$param
        if [ -n "$val" ];then
            echo $param=$val >> $CmdFile
        fi
    done

    # initialise sequence with haya
    haya $SeqName
    if ! [ -e ${SeqName}-0000.$ExtModels ]; then
        echo "*** Something went wrong -> ${SeqName}-0000.$ExtModels not found. ***"
        cd $BaseDir
        return
    fi

    # launch sequence with cles
    cles $SeqName
    summary $SeqName

    # isolate PMS and compress it to save storage space
    store_PMS

    # go back into base directory for the next sequence
    cd $BaseDir
}                                            


#==================================
# Main
#==================================
# exit if the host directory is not existing
if ! [ -d $path ];then
  echo "*** Error: the directory path=$path does not exist. Check config.sh ***"
  exit 1
fi

# exit if the long term storage directory is not existing
if [ $LtStorageDir != None ] && [ $LtStorageDir != none ] && ! [ -d $LtStorageDir ];then
  echo "*** Error: the directory LtStorageDir=$LtStorageDir does not exist. Check config.sh ***"
  exit 1
fi

# check the number of arguments
if ([ $FourParams = true ] && [[ $# -ne 8 ]]) || ([ $FourParams = false ] && [[ $# -ne 6 ]]); then
    echo '*** Error: wrong number of arguments. Expected: Mmin Mmax Xmin Xmax Zmin Zmax, and Omin Omax if there are four free parameters ***'
    exit 1
fi

# get extrema
Mmin=$1                            # Minimal mass step to compute (included)
Mmax=$2                            # Maximal mass step to compute (included)
Xmin=$3                            # Minimal  X step to compute (included)
Xmax=$4                            # Maximal  X step to compute (included)
Zmin=$5                            # Minimal  Z step to compute (included)
Zmax=$6                            # Maximal  Z step to compute (included)
if [ $FourParams = true ]; then
    Omin=$7                        # Minimal Ov step to compute (included)
    Omax=$8                        # Maximal Ov step to compute (included)
    # call the hc bash function for each parameter set
    for Mass in $(grid_values $Mmin $Mstep $Mmax); do 
        for X in $(grid_values $Xmin $Xstep $Xmax); do 
            for Z in $(grid_values $Zmin $Zstep $Zmax); do 
                for AlphaOver in $(grid_values $Omin $Ostep $Omax); do 
                    SeqName=M${Mass}.X${X}.Z${Z}.Ov${AlphaOver}
                    echo $SeqName
                    hc
                done
            done
        done
    done
else
    # call the hc bash function for each parameter set
    for Mass in $(grid_values $Mmin $Mstep $Mmax); do 
        for X in $(grid_values $Xmin $Xstep $Xmax); do 
            for Z in $(grid_values $Zmin $Zstep $Zmax); do 
                SeqName=M${Mass}.X${X}.Z${Z}
                echo $SeqName
                hc
            done
        done
    done
fi
