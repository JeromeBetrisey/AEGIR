#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Created on Tue Nov 24 16:30:30 2020
Last modified on Thu Jan 28 2021

@author: Jérôme Bétrisey

Note: This code is poorly written and could be optimized

Explanation: This code corrects the mode identification in .freq files from LOSC (version 42.2, Scuflaire et al. 2008).
             The corrected error is a weakness of the code to identify the low radial order l1 modes (n<Nmax) in the 
             NbModels last models before the cutoff at the end of the MS. If a problem is detected for the l2, the frequencies are 
             probably shifted and must be recomputed carefully.
             Warning: the l1 modes are renumbered backwards from the last one, assuming that no mode is missing. If a mode is 
             missing in the file, the new identification is wrong.
             
"""

#################################################
####  IMPORTS
#################################################

import sys
import glob
import numpy as np


#################################################
####  Classes
#################################################

class FreqFileClass:
    #################################################
    ####  Class Initialisation
    #################################################
    
    def __init__(self,FilePath):
        self.x = None           # dummy attribute initialisation to store the data from the freqfile
        self.path = FilePath    # path of the .freq file
        self.__get_data()       # read the data from the freqfile and update self.x & self.FreqName



    #################################################
    ####  Class Routines
    #################################################
     
    def __get_data(self):
        l,n,freq,afreq,inertia = np.loadtxt(self.path,skiprows=1,unpack=True)
    
        lmax = int(np.amax(l))
        rl       = []
        rn       = []
        rfreq    = []
        rafreq   = []
        rinertia = []
    
        for i in range(lmax+1):
            it_pos = np.where(l==i)
            rl.append(l[it_pos])
            rn.append(n[it_pos])
            rfreq.append(freq[it_pos])
            rafreq.append(afreq[it_pos])
            rinertia.append(inertia[it_pos])
            
        self.x = [np.array(rl,dtype=object),np.array(rn,dtype=object),np.array(rfreq,dtype=object),np.array(rafreq,dtype=object),np.array(rinertia,dtype=object)]


    #################################################
    #################################################
        
    def __check_problem(self,n1):
        DiffArray = np.diff(n1)
        ProblematicElementsPos = np.where(DiffArray != 1)[0]
        if len(ProblematicElementsPos) == 0:
            return False # the identification of the l1 is correct; should not occur

        nmin = np.amin(n1[ProblematicElementsPos])
        if nmin<=0:
            return False # you must check it manually (mixte modes)

        nmax = np.amax(n1[ProblematicElementsPos])
        if nmax<Nmax:
            corr_n1 = np.arange(n1[-1]-len(n1)+1,n1[-1]+1)
            if len(corr_n1) == len(n1):
                self.x[1][1] = corr_n1
                return True # you can correct it automatically
            else:
                return False # unexpected problem
        else:
            return False # you must check it manually

        
    
    #################################################
    #################################################
        
    def __WriteCorrectedFile(self):
        l       = np.hstack(self.x[0])
        n       = np.hstack(self.x[1])
        freq    = np.hstack(self.x[2])
        afreq   = np.hstack(self.x[3])
        inertia = np.hstack(self.x[4])
        data    = np.array([l,n,freq,afreq,inertia]).T
        
        header = ' l n  angular frequency(mu Hz)   adimensional frequency  inertia'
        fmt = '    %1.0f %4.0f %22.15E %22.15E %22.15E'
        np.savetxt(self.path,data,header=header,fmt=fmt,comments='')
        
    
    #################################################
    #################################################
        
    def CorrectFreqFile(self):
        Done = self.__check_problem(self.x[1][1])
        if Done == True:
            self.__WriteCorrectedFile()
            return True
        else:
            return False
   
     
        
#################################################
####  ROUTINES
#################################################     

def GetDiagnostic(FreqFileName):
    # check frequencies:
    freq = np.loadtxt(FreqFileName+'.'+Ext,skiprows=1,usecols=2)
    if np.any(freq==0):
        return False # problem with the frequencies -> manual check required
        
    
    # get problematic number
    ProbNum = int(FreqFileName[-4:])
    
    # get number range of sequence
    FreqFiles = glob.glob('*.'+Ext)
    Max = 0
    for file in FreqFiles:
        num = int(file[:-(len(Ext)+1)][-4:])
        if num>=Max:
            Max=num
   
    # if problem in the NbModels last models of the sequence
    if ProbNum > Max-NbModels:
        M = FreqFileClass(FreqFileName+'.'+Ext)
        Done = M.CorrectFreqFile()
        return Done # if true: the file is automatically corrected
    else:
        return False # the file is not automatically corrected
                
        

#################################################
####  MAIN
#################################################
       
if __name__ == "__main__":
    # get arguments from terminal
    FreqFile         = sys.argv[1]
    Ext              = sys.argv[2]
    Nmax             = int(sys.argv[3])
    NbModels         = int(sys.argv[4])
    
    # Correct file if allowed case
    Done = GetDiagnostic(FreqFile)
    print(Done)
