"""Rough junction-temperature check against Denk & Bakran 2015 (doi 10.1155/2015/652389), Fig. 13. No MATLAB. NOT a validation:
modulation index, power factor, coolant temperature and heatsink resistance are not given in the paper, and the current is never steady for long.
Module FF225R12ME4 (paper ref. 28); values from the FF225R12ME4_B11 datasheet Rev 1.10 tables 2 and 4. 600 V and 5 kHz are stated for the double-pulse test and assumed here."""
import math,numpy as np,quasi_modelA as q
A=np.array;v0=.85                              # knee voltage assumed
r=(A([1.85,2.10,2.15])-v0)/225;q.DEV=dict(ff=dict(np=1,kv=1.3,kvrec=.6,kErecI=.6,type='IGBT',Tj=A([25,125,150]),I2=[225,450],V2=np.c_[v0+225*r,v0+450*r],
 Vd2=A([[1.65,2.1]]*3),Iref=225,Vref=600,Eon=A([6.8,12.5,15])*1e-3,Eoff=A([17,26.5,29.5])*1e-3,Erec=A([10,18,20])*1e-3,   # diode values are placeholders; they do not affect the IGBT temperature
 Ig=A([0,225,450]),sOn=A([0,1,2]),sOff=A([0,1,2]),RgOn=1.6,RgOff=1.6,RgInt=3.3,kRgOn=0,kRgOff=0,RthT=.14+.031,RthD=.3,Tf=25,tdead=2e-6))
for I,label in((300,'t = 18-20 s'),(330,'t = 13.5-15 s')):
    x=[(q.loss('ff',600,I,m*300,ph,fsw=5e3)) for m in(.1,.5,1) for ph in(0,math.acos(.8),math.pi)]
    w=[(p['PcondT']+p['Pon']+p['Poff'])/6 for p in x];d=[p['TjT']-25 for p in x]
    print(f'{label}: {I} A peak, IGBT loss {min(w):.0f}-{max(w):.0f} W, calculated rise above heatsink {min(d):.0f}-{max(d):.0f} K')
