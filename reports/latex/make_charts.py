import csv, matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from PIL import Image
D='../../experiments/'
plt.rcParams.update({'font.family':'serif','font.size':9,'axes.linewidth':0.6,'axes.grid':True,'grid.color':'0.85','grid.linewidth':0.5,'legend.frameon':False})
def rd(f): return list(csv.DictReader(open(D+f)))
B,O,G,R='#1f5fa8','#d9702a','#2e8b57','#8a8a8a'
def save(n): plt.tight_layout(); plt.savefig(n+'.pdf'); plt.close()
# 1 snr
a=rd('ura-2x2-snr-sweep.csv'); b=rd('ura-4x4-snr-sweep.csv')
fig,ax=plt.subplots(figsize=(5.2,3.0))
for r,l,m,ls,c in((a,'2x2 array','o','-',O),(b,'4x4 array','s','-',B)):
    ax.plot([float(x['snr_db']) for x in r],[float(x['rmse_angle_deg']) for x in r],ls,color=c,marker=m,ms=3.5,lw=1.4,label=l)
ax.axhline(5,color=R,lw=0.8,ls=':'); ax.text(-24.5,5.6,'5 degree gross failure line',fontsize=7.5)
ax.set_yscale('log'); ax.set_xlabel('Per antenna SNR (dB)'); ax.set_ylabel('RMSE (degrees)'); ax.legend()
save('figs/f_snr')
# 2 spacing
t=rd('ura-spacing-tolerance.csv')
fig,ax=plt.subplots(figsize=(5.2,3.0))
x=[float(r['d_over_lambda']) for r in t]
ax.plot(x,[float(r['fails_az60_pct']) for r in t],'-',color=O,marker='o',ms=3,lw=1.4,label='Source at 60 degrees')
ax.plot(x,[float(r['fails_az30_pct']) for r in t],'-',color=B,marker='s',ms=3,lw=1.4,label='Source at 30 degrees')
ax.axvline(0.536,color=R,ls=':',lw=0.8); ax.axvline(0.5,color=R,ls=':',lw=0.8)
ax.text(0.5,50,'0.5',rotation=90,ha='right',va='center',fontsize=7.5); ax.text(0.536,50,'0.536',rotation=90,ha='left',va='center',fontsize=7.5)
ax.set_xticks([0.4,0.45,0.5,0.55,0.6]); ax.set_xlabel('Spacing (wavelengths)'); ax.set_ylabel('Gross failures (%)'); ax.legend(loc='upper left')
save('figs/f_spacing')
# 3 two source
fig,ax=plt.subplots(figsize=(5.2,3.0))
spec=[('ura-2x2-two-source.csv','A same elevation','2x2, same elevation',':','o',O),('ura-2x2-two-source.csv','B diagonal','2x2, diagonal','--','o',O),('ura-4x4-two-source.csv','A same elevation','4x4, same elevation','-','s',B),('ura-4x4-two-source.csv','B diagonal','4x4, diagonal','-.','s',B)]
for f,L,lab,ls,m,c in spec:
    rr=sorted([r for r in rd(f) if r['layout']==L],key=lambda r:float(r['true_sep_deg']))
    ax.plot([float(r['true_sep_deg']) for r in rr],[100*float(r['resolved_music']) for r in rr],ls,color=c,marker=m,ms=3.2,lw=1.4,label=lab)
ax.set_xscale('log'); ax.set_xlabel('Angle between the two sources (degrees)'); ax.set_ylabel('Resolved (%)'); ax.set_ylim(-5,105); ax.legend(loc='center',fontsize=7.5)
save('figs/f_two')
# 4 correlation
c=rd('method-comparison-correlation.csv'); x=[float(r['correlation']) for r in c]
fig,ax=plt.subplots(figsize=(5.2,3.0))
for k,l,ls,m,col in(('plain_MVDR','MVDR','--','o',O),('plain_MUSIC','MUSIC','--','o',B),('fb_MVDR','MVDR with forward backward averaging','-','s',O),('fb_MUSIC','MUSIC with forward backward averaging','-','s',B)):
    ax.plot(x,[100*float(r[k]) for r in c],ls,color=col,marker=m,ms=3.2,lw=1.4,label=l)
ax.set_xlabel('Correlation between the two sources'); ax.set_ylabel('Resolved (%)'); ax.set_ylim(-5,105); ax.legend(loc='lower left',fontsize=7.5)
save('figs/f_corr')
# 5 channel
e=rd('ura-channel-errors-doa.csv'); x=[float(r['phase_spread_deg']) for r in e]
fig,ax=plt.subplots(figsize=(5.2,3.0))
ax.plot(x,[float(r['rmse_uncal_deg']) for r in e],'-',color=O,marker='o',ms=3.2,lw=1.4,label='Uncalibrated')
ax.plot(x,[float(r['rmse_cal_deg']) for r in e],'-',color=B,marker='s',ms=3.2,lw=1.4,label='Broadside calibrated')
ax.set_yscale('log'); ax.set_xlabel('Per channel phase spread (degrees)'); ax.set_ylabel('RMSE (degrees)'); ax.legend()
save('figs/f_chan')
# 6 power only
p=rd('power-only-snr.csv')
fig,ax=plt.subplots(figsize=(5.2,3.0))
for (b,m,l,ls,mk,col) in(('random','MUSIC full','Full array, noise like beacon','-','o',O),('random','MUSIC power','Power only, noise like beacon','--','o',O),('cw','MUSIC full','Full array, steady tone','-','s',B),('cw','MUSIC power','Power only, steady tone','--','s',B)):
    rr=sorted([r for r in p if r['beacon']==b and r['method']==m],key=lambda r:float(r['snr_db']))
    ax.plot([float(r['snr_db']) for r in rr],[float(r['rmse_deg']) for r in rr],ls,color=col,marker=mk,ms=3.2,lw=1.4,label=l)
ax.set_yscale('log'); ax.set_xlabel('Per antenna SNR (dB)'); ax.set_ylabel('RMSE (degrees)'); ax.legend(fontsize=7.5)
save('figs/f_power')
# butler selection (read from plot, approximate)
fig,ax=plt.subplots(figsize=(5.2,2.8))
xs=[-20,-18,-16,-14,-12,-10]; ys=[39,48,62,79,94.5,100]
ax.plot(xs,ys,'-',color=B,marker='o',ms=3.5,lw=1.4); ax.set_xlabel('Per antenna SNR (dB)'); ax.set_ylabel('Correct port chosen (%)'); ax.set_ylim(0,105)
save('figs/f_butler')
