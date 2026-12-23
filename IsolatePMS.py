#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Created on Wed Sep  2 17:09:54 2020
Last modified on Thu Jan 28 2021

@author: Jérôme Bétrisey

Note: The terminal call is python3 IsolatePMS.py YourModelName ExtModels

Explanation: This code isolates the PMS. A model with |Xc(time step i) - Xc(time step 0)|<0.01 is considered as a PMS model.
             The input file is the summary file generated with the command "summary" in CLES (version 19.2 from September 2020,
             Scuflaire et al. 2008).

"""

#################################################
####  IMPORTS
#################################################

import os
import sys
import numpy as np


#################################################
####  DATA
#################################################

ModelName        = sys.argv[1]
ExtModels        = sys.argv[2]
SummaryPath      = ModelName+'-sum.txt'


#################################################
####  MAIN
#################################################

# create host directory for the files of the pre-main sequence
host_dir = 'PMS_models'
mkdir_command = 'mkdir '+host_dir
os.system(mkdir_command)


# get the Xc from summary file
try:
    Xc = np.loadtxt(SummaryPath,usecols=4)
except:
    sys.exit("File unreadable")

for i in range(len(Xc)):
    if abs(Xc[i]-Xc[0])<0.01:
        fullname = ModelName+'-'+str(i).zfill(4)+'.'+ExtModels
        mv_command ='mv '+fullname+' ./'+host_dir+'/'
        print (fullname+' -> ./'+host_dir+'/')
        os.system(mv_command)
