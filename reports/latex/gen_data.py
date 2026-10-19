import csv,glob,os,re
D='../../experiments/'
order=[
('ura-2x2-snr-sweep','One source against SNR, 2x2 array (source at 30 degrees azimuth, 20 degrees elevation, 300 trials).'),
('ura-4x4-snr-sweep','One source against SNR, 4x4 array (same source, 300 trials).'),
('snr-all-arrays-all-algorithms','One source against SNR for the four element line, 2x2 and 4x4 arrays with all three algorithms, 300 trials, search on a half degree grid.'),
('snr-sweep-30deg','Original four element line SNR sweep at 30 degrees.'),
('ura-2x2-angle-sweep','One source against azimuth at 20 dB, 2x2 array, 300 trials.'),
('ura-4x4-angle-sweep','One source against azimuth at 20 dB, 4x4 array, 300 trials.'),
('angle-sweep-snr20','Original four element line angle sweep at 20 dB.'),
('ura-2x2-sweeps','Early 2x2 sweeps with 50 trials per point.'),
('ura-spacing-sweep','Beam width and accuracy against element spacing.'),
('ura-spacing-tolerance','Leakage and failures against spacing from 0.40 to 0.60 wavelength.'),
('ura-spacing-mismatch','Angle bias when the board spacing differs from the spacing the software assumes.'),
('ura-gain-vs-spacing','Gain and directivity against element spacing.'),
('ura-gain-vs-bits','Beam coverage and gain against phase shifter bit count.'),
('ura-4x4-tapering','Amplitude taper patterns on the 4x4 array.'),
('ura-4x4-tapering-weak-source','Tapering effect on a weak source next to a strong one on the 4x4 array.'),
('two-source-resolution','Original four element line two source resolution.'),
('ura-2x2-two-source','Two source resolution on the 2x2 array, 100 trials.'),
('ura-4x4-two-source','Two source resolution on the 4x4 array, 100 trials.'),
('ura-2x2-multipath','Coherent echo on the 2x2 array, 200 trials.'),
('ura-4x4-multipath','Coherent echo on the 4x4 array, 200 trials.'),
('method-comparison-snapshots','Method comparison against snapshot count.'),
('method-comparison-correlation','Method comparison against source correlation (fraction of trials resolved).'),
('method-comparison-resolution','Method comparison against source separation at three SNRs.'),
('method-comparison-wrong-L','MUSIC with the wrong source count.'),
('method-comparison-path-errors','Method comparison with per channel phase errors.'),
('method-comparison-runtime','Runtime per estimate.'),
('ura-channel-errors-doa','Direction error with channel errors, with and without broadside calibration.'),
('ura-channel-errors-steering','Steering loss with channel errors and two bit shifters.'),
('phase-shifter-lines','Switched line dimensions on FR 4.'),
('phase-shifter-states','Simulated phase shifter states at 5.8 GHz.'),
('phase-shifter-tolerance','Phase shifter tolerance to dielectric constant and line length error.'),
('power-only-snr','Power only direction finding against SNR for two beacon types.'),
('power-only-path-errors','Power only direction finding with channel errors, uncalibrated and calibrated.'),
('power-only-two-source','Power only two source resolution.'),
('find-then-steer','Find then steer loop over 50 directions.'),
('ura-2x2-beam-steering','Quantized beam steering against bit count.'),
('ura-vivaldi-element','Vivaldi element pattern.'),
('ura-vivaldi-gain','Gain with a Vivaldi stand in against the patch model.'),
('ura-vivaldi-doa','Direction finding with the Vivaldi stand in.'),
]
def esc(s):
    s=s.replace('_',' ').replace('%',r'\%').replace('&',r'\&').replace('#',r'\#')
    s=re.sub(r'(?<=\w)-(?=\w)',' ',s)
    return s
def fmt(v):
    v=v.strip()
    if v.lower()=='nan' or v=='': return 'n/a'
    try:
        f=float(v)
        if f==int(f) and abs(f)<1e6 and 'e' not in v.lower() and '.' not in v: t=str(int(f))
        else: t='%.3g'%f
        if abs(f)<1e-4: t='0'
        elif 'e' in t: t='%.2g'%f
        return t.replace('-',r'$-$')
    except: return esc(v).replace('-',' ')
out=[]
out.append(r'\section{Simulation Data Tables}'+'\nEvery output table saved from the simulations is reproduced here, rounded to three significant figures. Column names are the names used in the saved files. A value of n/a means the quantity was not defined for that row.\n')
for i,(f,desc) in enumerate(order,1):
    p=D+f+'.csv'
    if not os.path.exists(p): continue
    rows=list(csv.reader(open(p)))
    h=rows[0]; body=rows[1:]
    n=len(h)
    size=r'\scriptsize' if n<=8 else (r'\tiny' if n<=12 else r'\tiny')
    out.append(r'{'+size+r'\setlength{\tabcolsep}{3pt}'+'\n')
    out.append(r'\begin{longtable}{'+'r'*n+'}')
    out.append(r'\caption{'+esc(f.replace('-',' ').capitalize()).replace('Ura ','URA ').replace(' snr',' SNR').replace('Snr','SNR').replace(' doa',' direction finding').replace('30deg','30 degrees')+'. '+desc+r'}\\')
    out.append(r'\toprule'+'\n'+' & '.join(esc(x) for x in h)+r' \\ \midrule \endfirsthead')
    out.append(r'\toprule'+'\n'+' & '.join(esc(x) for x in h)+r' \\ \midrule \endhead')
    out.append(r'\bottomrule \endfoot')
    for r in body:
        if len(r)!=n: continue
        out.append(' & '.join(fmt(x) for x in r)+r' \\')
    out.append(r'\end{longtable}}'+'\n')
open('data.tex','w').write('\n'.join(out))
print(len(order))
