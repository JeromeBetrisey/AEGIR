#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Created on Mon Feb  15 17:09:54 2021
Last modified on Mon Feb 15 2021

@author: Jérôme Bétrisey

Explanation: This code can modify a pattern in the cmd file by another.

"""

#################################################
####  IMPORTS
#################################################

import sys


#################################################
####  DATA
#################################################

CmdFile = sys.argv[1]
Old     = sys.argv[2]
New     = sys.argv[3]


#################################################
####  MAIN
################################################# 
with open(CmdFile,'r') as f:
    content = f.read()

if Old in content:
    with open(CmdFile,'w') as f:
        f.write(content.replace(Old,New))
    print ('-> cmd file updated: '+Old+' -> '+New)
else:
    print ('*** Warning: '+Old+' not found in '+CmdFile+', cmd file not modified ***')
