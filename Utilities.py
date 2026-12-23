#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Created on Fri Feb 12 17:01:56 2021

@author: Jérôme Bétrisey

Explanation: This code outputs is grid steps and extrema in the form [[X1min,X1max,X1step], [X2min,X2max,X2step], ...]. The steps are given as input (from config.sh). In the branch 1, the extrema are the ones of the whole grid. In the branch 2, they are given as input. The branch 4 outputs the minimal value of one variable.
"""

#################################################
####  IMPORTS
#################################################

import sys
import glob
import numpy as np


#################################################
####  DATA
#################################################

InputVariables   = sys.argv[1]
Branch           = int(sys.argv[2])
Steps            = sys.argv[3]
if Branch == 2:
    Extrema = sys.argv[4]
if Branch == 4:
    CosmeticVar = sys.argv[4]


#################################################
####  ROUTINES
#################################################

def read_input(InputVariables):
    '''
    Parameters
    ----------
    InputVariables : String
        String of the form [Var_1,Var_2,...]

    Returns
    -------
    DecodedVariables: numpy.ndarray
        The string InputVariables converted in an numpy.ndarray
    '''
    # decode InputVariables string
    InputVariables.replace(" ","")
    InputVariables = InputVariables[1:]
    InputVariables = InputVariables[:-1]
    DecodedVariables = InputVariables.split(',')

    return DecodedVariables


#################################################
#################################################

def get_data():
    variables = read_input(InputVariables)
    if variables[0] != 'M' and variables[0] != 'Mass' and variables[0] != 'mass':
        print ('Error: The mass must be the first variable.')
        return
    N = len(variables)

    folders = glob.glob(variables[0]+'*/')
    x = []
    for folder in folders:
        tmp = []
        for i in range(N):
            if i+1 != N:
                tmp.append(float((folder.split(variables[i])[-1]).split('.'+variables[i+1])[0]))
            else:
                tmp.append(float((folder.split(variables[i])[-1]).split('/')[0]))
        x.append(tmp)
    x = np.array(x)

    steps = read_input(Steps)
    if len(steps) != N:
        print ('Error: one step per free parameter is expected.')
        return

    results = np.zeros((N,3))
    for i in range(N):
        var = np.unique(x[:,i])
        results[i,0] = var[0]  # min
        results[i,1] = var[-1] # max
        results[i,2] = float(steps[i]) # step

    if Branch == 4:
        pos = np.where(np.array(variables) == CosmeticVar)[0]
        if pos.size == 0:
            print ('Error: Unrecognized cosmetic variable')
            return
        print (results[pos[0],0])
        return

    if Branch == 2:
        extrema = read_input(Extrema)
        for i in range(N):
            results[i,0] = float(extrema[2*i])
            results[i,1] = float(extrema[2*i+1])

    print (np.array2string(results,separator=','))


#################################################
####  MAIN
#################################################
if (Branch == 1 or Branch == 2 or Branch == 4):
    get_data()
