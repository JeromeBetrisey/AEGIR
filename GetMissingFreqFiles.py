#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Created on Wed Dec  9 10:20:42 2020
Last modified on Mon March 14 2022

@author: Jérôme Bétrisey

Explanation: This code finds the missing frequencies files according to their number. The file pattern considered is of the following
             form: ***-0000.***.

"""

#################################################
####  IMPORTS
#################################################

import os
import sys
import glob as glob
import numpy as np


#################################################
####  DATA
#################################################

ModelName        = sys.argv[1]
Config           = int(sys.argv[2]) # if Config=1, you are in the case "AIMSG is missing". If Config=2, you are in the case, where AIMSG is empty or partially empty.
ExtModel         = sys.argv[3]
ExtFrequencies   = sys.argv[4]

#################################################
####  ROUTINES
#################################################

def get_minmax_models():
    path_current = os.getcwd()
    path_parent  = os.path.abspath(os.path.join(path_current, os.pardir))
    if Config==1:
        DatFiles = glob.glob(path_current+'/*.'+ExtModel)
    elif Config==2:
        DatFiles = glob.glob(path_parent+'/*.'+ExtModel)
    else: # unknown Config
        return 9999,0

    Min = 9999
    Max = 0
    s2  = len(ExtModel) + 1
    s1  = s2 + 4
    for file in DatFiles:
        num = int(file[-s1:-s2])
        if num>=Max:
            Max=num
        if num<=Min:
            Min=num

    return Min,Max


#################################################
#################################################    
    
def get_missing_elements():
    # get extrema from the models
    Min,Max = get_minmax_models()
    if Min == 9999 and Max == 0: # unable to find the .dat files
        return
    FullRange = [*range(Min,Max+1)]

    # find the missing .freq files
    FreqNumber = []
    FreqFiles  = glob.glob('*.'+ExtFrequencies)

    # AIMSG is empty
    if len(FreqFiles) == 0:
        print (ModelName+' {:.0f} {:.0f}'.format(Min,Max))
        return

    # AIMSG is not empty
    s2 = len(ExtFrequencies) + 1
    s1 = s2 + 4
    for file in FreqFiles:
        num = int(file[-s1:-s2])
        FreqNumber.append(num)
   
    return np.setdiff1d(FullRange,FreqNumber)


#################################################
#################################################
    
def output():
    mis_list = get_missing_elements()
    
    if mis_list is None:
        return
    if len(mis_list) == 0:
        return
    if len(mis_list) == 1:
        print (ModelName+' {:.0f} {:.0f}'.format(mis_list[0],mis_list[0]))
    else:
        boundaries = [mis_list[0]]
        for i in range(len(mis_list)-1):
            if mis_list[i+1] != mis_list[i]+1:
                boundaries.append(mis_list[i])
                boundaries.append(mis_list[i+1])
        boundaries.append(mis_list[-1])
        
        for i in range(0,len(boundaries),2):
            print (ModelName+' {:.0f} {:.0f}'.format(boundaries[i],boundaries[i+1]))
       
        
#################################################
####  MAIN
#################################################
            
if __name__ == "__main__":        
    output()
