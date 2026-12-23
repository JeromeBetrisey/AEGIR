#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Created on Wed Sep  2 17:09:54 2020
Last modified on Mon March 14 2022

@author: Jérôme Bétrisey

Explanation: This code checks that a CLES (version 19.2 from September 2020, Scuflaire et al. 2008) ended correctly. Please adapt
             the validation criteria in the MAIN section according to your needs. Also make sure that you print the validation criteria 
             in the .log file with CLES.

"""

#################################################
####  IMPORTS
#################################################

import sys
import os


#################################################
####  DATA
#################################################

ModelName        = sys.argv[1]
LogFile = ModelName+'-cles.log'


#################################################
####  ROUTINES
#################################################

def get_info_line(inputFile):
    if (os.path.isfile(inputFile)):
        with open(inputFile,"r",encoding="ISO-8859-1") as f:
            lines = f.readlines()
        if len(lines) < 4:
            return 'incomplete'
    
        return lines[-4].strip('\n')
    else:
        return 'error'


#################################################
####  MAIN
#################################################

StopMessage=get_info_line(LogFile)
if StopMessage == 'error':
    print (ModelName+' -> error: log file not found')
elif StopMessage == 'incomplete':
    print (ModelName+' -> error: log file incomplete')
elif 'I have reached the end of the MS' not in StopMessage:# and 'I have reached the lower numax limit' and 'age' not in StopMessage:
    print (ModelName+' -> '+StopMessage)
