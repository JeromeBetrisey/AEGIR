#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Created on Fri Feb 12 17:01:56 2021

@author: Jérôme Bétrisey

Explanation: This code computes the number of sequences in the grid, the number of models and the number of frequencies files. In addition, it produces a plot of number of models per sequence to check if you may have ponderation issues within the grid. It can especially happen with grids merging.

Branch 1: called by GRID.sh 4. The counts are stored in an index (csv file) with one line per sequence:
              sequence,n_models,n_freq,n_modes
          If UseIndex=true, the sequences that are already complete in the index (n_models = n_freq) are not counted again. The
          missing or incomplete sequences are always counted again. If UseIndex=false, everything is counted again and the index
          is rebuilt from scratch.
Branch 2: call with python3 GridPonderation.py 2 [index file], from the GridDiagnostic/current folder. It prints the sequences of 
          the index for which the number of models and the number of frequencies files do not match.
"""

#################################################
####  IMPORTS
#################################################

import os
import sys
import csv
import glob
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from tqdm import tqdm


#################################################
####  DATA
#################################################
Branch                     = int(sys.argv[1])
if Branch == 1:
    root                   = sys.argv[2]
    AIMSG                  = sys.argv[3]
    DiagFolder             = sys.argv[4]
    IndexFile              = sys.argv[5]
    GridPonderationFile    = sys.argv[6]
    CountModes             = sys.argv[7]
    UseIndex               = sys.argv[8]
    ExtModels              = sys.argv[9]
    ExtFrequencies         = sys.argv[10]
    tol                    = float(sys.argv[11])
    InputVariables         = sys.argv[12]
    InputData              = sys.argv[13]
elif Branch == 2:
    IndexFile              = sys.argv[2] if len(sys.argv) > 2 else 'grid_index.csv'
else:
    print ('Error: Unrecognized branch number')


#################################################
####  ROUTINES
#################################################

def read_input(InputVariables,InputData):
    '''
    Parameters
    ----------
    InputVariables : String
        String of the form [Var_1,Var_2,...], where Var_i are the stellar 
        variables (Mass,X,Z,...). Warning: we assume that Var_1 is the mass.
    InputData : String
        String of the form [[Var_1 min, Var_1 max, Var_1 step],...] that 
        contains the extrema and the step length

    Returns
    -------
    DecodedVariables: numpy.ndarray
        The string InputVariables converted in an numpy.ndarray
    DecodedData : numpy.ndarray
        The string InputData converted in an numpy.ndarray

    '''
    # decode InputVariables string
    Nvar = len(InputVariables.split(','))
    InputVariables.replace(" ","")
    InputVariables = InputVariables[1:]
    InputVariables = InputVariables[:-1]
    DecodedVariables = InputVariables.split(',')
    if DecodedVariables[0] != 'M' and DecodedVariables[0] != 'Mass' and DecodedVariables[0] != 'mass':
        print ('Error: The mass must be the first variable.')
        return
    
    # decode InputData string 
    if InputData[:2] == '[[':
        InputData = InputData[1:]
    if InputData[-2:] == ']]':
        InputData = InputData[:-1]
    InputData = InputData[1:]
    InputData = InputData[:-1]

    VarData = InputData.split('],[')
    
    # sanity check
    if Nvar != len(VarData):
        print ('Error: Incorrect input format')
        return
    
    DecodedData = np.zeros((Nvar,3))
    for i in range(Nvar):
        Xmin,Xmax,Xstep = VarData[i].split(',')
        DecodedData[i,0] = float(Xmin) 
        DecodedData[i,1] = float(Xmax) 
        DecodedData[i,2] = float(Xstep) 
    
    return DecodedVariables,DecodedData
        
           
#################################################
#################################################

def for_recursive(number_of_loops, range_list, execute_function, current_index=0, iter_list = []):
    if iter_list == []:
        iter_list = [0]*number_of_loops

    if current_index == number_of_loops-1:
        for iter_list[current_index] in range_list[current_index]:
            execute_function(iter_list)
    else:
        for iter_list[current_index] in range_list[current_index]:
            for_recursive(number_of_loops, iter_list = iter_list, range_list = range_list,  current_index = current_index+1, execute_function = execute_function) 


#################################################
#################################################


def _make_gen(reader):
    b = reader(1024 * 1024)
    while b:
        yield b
        b = reader(1024*1024)

def rawgencount(filename):
    with open(filename, 'rb') as f:
        f_gen = _make_gen(f.raw.read)
        return sum( buf.count(b'\n') for buf in f_gen )


#################################################
#################################################

def read_index(path):
    # index: {sequence name: (number of models, number of frequencies files, number of modes)}
    index = {}
    if os.path.isfile(path):
        with open(path,'r',newline='') as f:
            for row in csv.DictReader(f):
                index[row['sequence']] = (int(row['n_models']),int(row['n_freq']),int(row['n_modes']))
    return index

def write_index(path,index):
    # write in a temporary file first, to keep the previous index if the code is interrupted
    with open(path+'.tmp','w',newline='') as f:
        writer = csv.writer(f,lineterminator='\n')
        writer.writerow(['sequence','n_models','n_freq','n_modes'])
        for seq in sorted(index):
            writer.writerow([seq,*index[seq]])
    os.replace(path+'.tmp',path)

def is_complete(entry):
    # tells if the sequence can be taken from the index without counting it again
    if entry is None:
        return False
    cnt_models,cnt_freq,cnt_modes = entry
    if cnt_models == 0 or cnt_models != cnt_freq:
        return False
    return CountModes != 'true' or cnt_modes != 0 # the modes may not have been counted previously


#################################################
#################################################

def get_nb_decimals(Variables):
    # number of decimals of each variable in the names of the sequences, e.g. [2,2,3] for M1.10.X0.70.Z0.010
    folders = glob.glob(root + Variables[0] + '*/')
    if len(folders) == 0:
        sys.exit('Error: no sequence found in '+root)
    name = os.path.basename(folders[0][:-1])
    decimals = []
    for i in range(len(Variables)):
        value = name.split(Variables[i])[-1]
        if i+1 != len(Variables):
            value = value.split('.'+Variables[i+1])[0]
        decimals.append(len(value.split('.')[1]) if '.' in value else 0)
    return decimals


#################################################
#################################################

def get_counts(Variables,Data,NN,index):
    # initialisation of important variables
    N = len(Variables)
    sequencies = []

    # get the number of decimals
    decimals = get_nb_decimals(Variables)

    # get variables ranges
    range_list = []
    for i in range(len(Variables)):
        range_list.append(Data[i,0]+Data[i,2]*np.arange(NN[i]))

    # core function for the for loops
    def build_sequence_name(index_list):
        seq = ''
        for i in range(len(index_list)):
            seq += Variables[i]+'{1:.{0}f}'.format(decimals[i],index_list[i])+'.'
        sequencies.append(seq[:-1])

        return
  
    # call recursive for loops 
    for_recursive(range_list = range_list, execute_function = build_sequence_name , number_of_loops = N)

    # get various counts
    counts_models = np.zeros_like(sequencies,dtype=np.int64)
    counts_freq   = np.zeros_like(sequencies,dtype=np.int64)
    counts_modes  = np.zeros_like(sequencies,dtype=np.int64)
    for i in tqdm(range(len(sequencies)),desc="Progress"):
        seq = sequencies[i]
        if not is_complete(index.get(seq)):
            # get files
            list_models = [f for f in glob.glob(root + seq + '/*.' + ExtModels) if '-atm-' not in f] # atm: temporary files
            list_freq   = glob.glob(root + seq + '/' + AIMSG + '/*.' + ExtFrequencies)

            # get counts
            cnt_freq   = len(list_freq)
            cnt_models = len(list_models)
            if cnt_models == 0:
                cnt_models = cnt_freq # you copied the .freq files from another grid but not the .dat to save storage
            cnt_modes = 0
            if CountModes == 'true':
                for freq in list_freq:
                    cnt_modes += max(rawgencount(freq)-1,0) # -1 for the header
            index[seq] = (cnt_models,cnt_freq,cnt_modes)

        counts_models[i],counts_freq[i],cnt_modes = index[seq]
        if CountModes == 'true':
            counts_modes[i] = cnt_modes

    return counts_models, counts_freq, counts_modes
    

#################################################
#################################################

def output(root_diagfolder,counts_models,counts_freq,counts_modes,jump,Variables,Data):
    nb_sequences   = len(counts_models)
    nb_models      = sum(counts_models)
    nb_frequencies = sum(counts_freq)
    nb_modes       = sum(counts_modes)
    
    with open(root_diagfolder + GridPonderationFile, 'w') as f:
        f.write('#===========================================\n')
        f.write('# Summary\n')
        f.write('#===========================================\n')  
        for i in range(len(Variables)):
            f.write(Variables[i].strip()+'min'+' '*(17-len(Variables[i]))+':  {:.3f}\n'.format(Data[i,0]))
            f.write(Variables[i].strip()+'max'+' '*(17-len(Variables[i]))+':  {:.3f}\n'.format(Data[i,1]))
            f.write(Variables[i].strip()+'step'+' '*(16-len(Variables[i]))+':  {:.3f}\n'.format(Data[i,2]))
        f.write('Number of sequences :  {:.0f}\n'.format(nb_sequences))
        f.write('Number of models    :  {:.0f}\n'.format(nb_models))
        f.write('Number of modes     :  {:.0f}\n'.format(nb_modes))
        f.write('Computed models     :  {:.0f}\n'.format(nb_frequencies))
        f.write('Remaining models    :  {:.0f}\n'.format(nb_models-nb_frequencies))
        f.write('Progression [%]     :  {:.1f}\n'.format(nb_frequencies/nb_models*100))
        f.write('\n')
        f.write('\n')
        f.write('#===========================================\n')
        f.write('# Significative jumps\n')
        f.write('#===========================================\n')
        for i in range(len(jump)):
            f.write('{:.2f} Msun\n'.format(jump[i]))


#################################################
#################################################

def get_ponderation(InputVariables,InputData):
    # get input variables and data
    out = read_input(InputVariables,InputData)
    if out is None:
        sys.exit(1)
    Variables,Data = out

    # get number of points in each direction 
    NN = []
    for i in range(len(Variables)):
        NN.append(int(np.floor((Data[i,1]-Data[i,0])/Data[i,2]+1e-6))+1)

    # short names
    Nm    = NN[0]
    Nphys = np.prod(NN[1:])
    Mmin  = Data[0,0]
    
    # get counts and update the index
    root_diagfolder = root + DiagFolder + '/current/'
    index = read_index(root_diagfolder + IndexFile) if UseIndex == 'true' else {}
    counts_models,counts_freq,counts_modes = get_counts(Variables,Data,NN,index)
    if sum(counts_models) == 0:
        sys.exit('Error: no model found in the specified range')
    write_index(root_diagfolder + IndexFile,index)
    rcounts_mod = np.reshape(counts_models,(Nm,Nphys))  
    
    # analyse model counts  
    color_cycle = plt.rcParams['axes.prop_cycle'].by_key()['color']
    CN = 0
    Masses = Mmin+Data[0,2]*np.arange(Nm)
    mean_counts = np.zeros(Nm)
    jump = []

    plt.figure(dpi=150)
    for i in range(Nm):
        mean_counts[i] = np.mean(rcounts_mod[i])
        if i > 0:
            if mean_counts[i]/mean_counts[i-1]>tol or mean_counts[i]/mean_counts[i-1]<tol**-1:
                jump.append(Masses[i])
                CN+=1
        plt.plot(Masses[i]*np.ones(Nphys),rcounts_mod[i],'.',color=color_cycle[CN%len(color_cycle)],alpha=0.5)
    plt.plot(Masses,mean_counts,'k--',label='mean')
    plt.legend()
    plt.xlabel(r'Stellar Mass $(M_\odot)$')
    plt.ylabel('Number of models in sequence')
    plt.savefig(root_diagfolder + 'GridPonderation.png')
    plt.savefig(root_diagfolder + 'GridPonderation.eps')
    
    # text output
    output(root_diagfolder,counts_models,counts_freq,counts_modes,jump,Variables,Data)


#################################################
#################################################

def get_wrong_models(path):
    if not os.path.isfile(path):
        print ('Error: '+path+' not found')
        return
    for seq,(cnt_models,cnt_freq,cnt_modes) in read_index(path).items():
        if cnt_models != cnt_freq:
            print (seq+'  models: {:.0f}  freq: {:.0f}'.format(cnt_models,cnt_freq))


#################################################
####  MAIN
#################################################
if Branch == 1:    
    get_ponderation(InputVariables,InputData)
elif Branch == 2:
    get_wrong_models(IndexFile)
