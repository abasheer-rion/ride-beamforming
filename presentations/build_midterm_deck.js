const pptxgen = require('pptxgenjs');
const fs = require('fs');
const path = require('path');
const pptx = new pptxgen();
pptx.layout = 'LAYOUT_WIDE';
pptx.author = 'RIDE Beamforming Project';
pptx.subject = 'Midterm update on receiving and steering';
pptx.title = 'Finding and Steering a 5.8 GHz Signal';
pptx.theme = { headFontFace: 'Arial', bodyFontFace: 'Arial', lang: 'en-US' };
const root='/Users/ayanbasheer/Projects/ride-beamforming';
const C={ink:'222B2F',teal:'087E83',gray:'59676C',orange:'C66A3D',blue:'236A9F',green:'188678',white:'FFFFFF',pale:'F2F6F6',line:'D7DEDF'};
function text(s,t,x,y,w,h,size=18,o={}){s.addText(t,{x,y,w,h,fontFace:'Arial',fontSize:size,bold:o.bold||false,color:o.color||C.ink,align:o.align||'left',valign:o.valign||'mid',margin:0,fit:'shrink',isTextBox:true});}
function title(s,t,sub=''){s.background={color:C.white};text(s,t,.62,.32,12.1,.65,28,{bold:true});if(sub)text(s,sub,.64,1.00,12,.35,14,{color:C.gray});}
function slide(t,sub=''){const s=pptx.addSlide();title(s,t,sub);return s;}
function bullets(s,arr,x,y,w,size=18,step=.7){arr.forEach((v,i)=>s.addText(v,{x,y:y+i*step,w,h:step-.06,fontFace:'Arial',fontSize:size,color:C.ink,margin:0,fit:'shrink',valign:'mid',bullet:{indent:size},hanging:4,isTextBox:true}));}
function notes(s,arr){s.addNotes(arr.map(v=>'• '+v).join('\n'));}
function card(s,x,y,w,h,head,body,accent=C.teal){s.addShape(pptx.ShapeType.rect,{x,y,w,h,rectRadius:.08,fill:{color:C.pale},line:{color:C.line,width:1}});s.addShape(pptx.ShapeType.rect,{x,y,w:.07,h,fill:{color:accent},line:{color:accent}});text(s,head,x+.22,y+.16,w-.4,.4,19,{bold:true,color:accent});text(s,body,x+.22,y+.68,w-.42,h-.83,16,{valign:'top'});}
function dot(s,x,y,d=.22,color=C.teal){s.addShape(pptx.ShapeType.ellipse,{x,y,w:d,h:d,fill:{color},line:{color}});}
function element(s,x,y,d=.20,color=C.teal){s.addShape(pptx.ShapeType.rect,{x,y,w:d,h:d,fill:{color},line:{color}});}
function array(s,x,y,rows,cols,spacing=.44,d=.20,label='',labelY=null){for(let r=0;r<rows;r++)for(let c=0;c<cols;c++)element(s,x+c*spacing,y+r*spacing,d);if(label)text(s,label,x-.18,labelY??(y+rows*spacing+.06),cols*spacing+.4,.48,15,{bold:true,align:'center'});}
function arrow(s,x,y,w){s.addShape(pptx.ShapeType.line,{x,y,w,h:0,line:{color:C.teal,width:2,endArrowType:'triangle'}});}
function roundPct(x){return Math.round(x*10)/10;}

// Build a clean, slide sized SNR chart from the saved experiment results.
const rows=fs.readFileSync(path.join(root,'experiments/snr-all-arrays-all-algorithms.csv'),'utf8').trim().split(/\r?\n/).slice(1).map(l=>{const [array,snr,algorithm,n,rmse,failures,pct]=l.split(',');return {array,snr:+snr,algorithm,pct:+pct};});
const chartDir=path.join(root,'results');
function lineChartSvg({filename,series,xValues,xLabel,yLabel,yMax=100,colors,titleText,footnote}){
 const W=1440,H=630,L=95,R=52,T=52,B=86,PW=W-L-R,PH=H-T-B;
 const X=v=>L+(v-xValues[0])/(xValues[xValues.length-1]-xValues[0])*PW;
 const Y=v=>T+PH-(v/yMax)*PH;
 let g=`<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}"><rect width="100%" height="100%" fill="white"/>`;
 g+=`<text x="${W/2}" y="32" text-anchor="middle" font-family="Arial" font-size="24" font-weight="bold" fill="#222B2F">${titleText}</text>`;
 for(let v=0;v<=yMax;v+=yMax===100?20:0.05){const yy=Y(v);g+=`<line x1="${L}" y1="${yy}" x2="${W-R}" y2="${yy}" stroke="#D7DEDF" stroke-width="1"/><text x="${L-14}" y="${yy+6}" text-anchor="end" font-family="Arial" font-size="17" fill="#59676C">${v}</text>`;}
 for(const xv of xValues){const xx=X(xv);g+=`<line x1="${xx}" y1="${T}" x2="${xx}" y2="${T+PH}" stroke="#EDF0F0" stroke-width="1"/><text x="${xx}" y="${T+PH+29}" text-anchor="middle" font-family="Arial" font-size="16" fill="#59676C">${xv}</text>`;}
 g+=`<line x1="${L}" y1="${T+PH}" x2="${W-R}" y2="${T+PH}" stroke="#59676C"/><line x1="${L}" y1="${T}" x2="${L}" y2="${T+PH}" stroke="#59676C"/>`;
 g+=`<text x="${L+PW/2}" y="${H-40}" text-anchor="middle" font-family="Arial" font-size="18" fill="#222B2F">${xLabel}</text><text transform="translate(24 ${T+PH/2}) rotate(-90)" text-anchor="middle" font-family="Arial" font-size="18" fill="#222B2F">${yLabel}</text>`;
 series.forEach((s,i)=>{const pts=s.values.map((v,j)=>`${X(xValues[j])},${Y(v)}`).join(' ');g+=`<polyline points="${pts}" fill="none" stroke="${colors[i]}" stroke-width="4" stroke-linejoin="round"/>`;s.values.forEach((v,j)=>{g+=`<circle cx="${X(xValues[j])}" cy="${Y(v)}" r="5" fill="white" stroke="${colors[i]}" stroke-width="3"/>`;});const lx=L+18+i*265;g+=`<line x1="${lx}" y1="${T+8}" x2="${lx+36}" y2="${T+8}" stroke="${colors[i]}" stroke-width="4"/><text x="${lx+47}" y="${T+14}" font-family="Arial" font-size="17" fill="#222B2F">${s.label}</text>`;});
 g+=`<text x="${W/2}" y="${H-10}" text-anchor="middle" font-family="Arial" font-size="14" fill="#59676C">${footnote}</text></svg>`;
 fs.writeFileSync(path.join(chartDir,filename),g);
}
const snrs=[...new Set(rows.map(r=>r.snr))].sort((a,b)=>a-b);
function snrPanelsSvg(){
 const W=1600,H=650,L=78,R=30,T=112,B=118,G=42,plotH=H-T-B,panelW=(W-L-R-2*G)/3;
 const algos=[['beamscan','Beamscan','#236A9F'],['mvdr','MVDR','#C56532'],['music','MUSIC','#188678']];
 const panels=[['ULA','ULA, 4 elements'],['2x2','2 by 2, 4 elements'],['4x4','4 by 4, 16 elements']];
 const xTick=[-20,-10,0,10,20,30];
 let g=`<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}"><rect width="100%" height="100%" fill="white"/><text x="${W/2}" y="35" text-anchor="middle" font-family="Arial" font-size="22" font-weight="bold" fill="#222B2F">Same signal range, same three methods</text>`;
 algos.forEach((a,i)=>{const x=430+i*245;g+=`<line x1="${x}" y1="70" x2="${x+36}" y2="70" stroke="${a[2]}" stroke-width="4"/><text x="${x+47}" y="76" font-family="Arial" font-size="18" fill="#222B2F">${a[1]}</text>`;});
 panels.forEach(([key,label],pi)=>{
  const left=L+pi*(panelW+G), right=left+panelW, top=T, bottom=T+plotH;
  const px=v=>left+(v+25)/55*panelW, py=v=>bottom-v/100*plotH;
  g+=`<text x="${(left+right)/2}" y="101" text-anchor="middle" font-family="Arial" font-size="20" font-weight="bold" fill="#222B2F">${label}</text>`;
  for(let v=0;v<=100;v+=20){const yy=py(v);g+=`<line x1="${left}" y1="${yy}" x2="${right}" y2="${yy}" stroke="#D7DEDF" stroke-width="1"/><text x="${left-9}" y="${yy+6}" text-anchor="end" font-family="Arial" font-size="15" fill="#59676C">${v}</text>`;}
  for(const v of xTick){const xx=px(v);g+=`<line x1="${xx}" y1="${top}" x2="${xx}" y2="${bottom}" stroke="#EDF0F0"/><text x="${xx}" y="${bottom+25}" text-anchor="middle" font-family="Arial" font-size="15" fill="#59676C">${v}</text>`;}
  g+=`<line x1="${left}" y1="${bottom}" x2="${right}" y2="${bottom}" stroke="#59676C"/><line x1="${left}" y1="${top}" x2="${left}" y2="${bottom}" stroke="#59676C"/>`;
  algos.forEach(([method,name,color])=>{const vals=snrs.map(snr=>{const found=rows.filter(r=>r.array===key&&r.snr===snr&&r.algorithm===method);return found[0]?.pct??0;});const points=vals.map((v,i)=>`${px(snrs[i])},${py(v)}`).join(' ');g+=`<polyline points="${points}" fill="none" stroke="${color}" stroke-width="3" stroke-linejoin="round"/>`;vals.forEach((v,i)=>g+=`<circle cx="${px(snrs[i])}" cy="${py(v)}" r="3.5" fill="white" stroke="${color}" stroke-width="2"/>`);});
 });
 g+=`<text transform="translate(21 ${T+plotH/2}) rotate(-90)" text-anchor="middle" font-family="Arial" font-size="17" fill="#222B2F">Trials over 5 degrees wrong, percent</text><text x="${W/2}" y="${H-60}" text-anchor="middle" font-family="Arial" font-size="17" fill="#222B2F">Signal to noise ratio, dB</text><text x="${W/2}" y="${H-18}" text-anchor="middle" font-family="Arial" font-size="14" fill="#59676C">12 levels from minus 25 to plus 30 dB. 300 trials per method at each level.</text></svg>`;
 fs.writeFileSync(path.join(chartDir,'snr-array-algorithm-comparison.svg'),g);
}
snrPanelsSvg();
const angleRows=fs.readFileSync(path.join(root,'experiments/ura-2x2-angle-sweep.csv'),'utf8').trim().split(/\r?\n/).slice(1).map(l=>l.split(',')).map(a=>({az:+a[0],azRmse:+a[6],elRmse:+a[7]}));
const angleXs=angleRows.map(r=>r.az);
lineChartSvg({filename:'ura2x2-angle-sweep-clean.svg',series:[{label:'Azimuth error',values:angleRows.map(r=>r.azRmse)},{label:'Elevation error',values:angleRows.map(r=>r.elRmse)}],xValues:angleXs,xLabel:'Known source azimuth, degrees',yLabel:'Average angle error, degrees',yMax:.25,colors:[`#${C.blue}`,`#${C.orange}`],titleText:'A one signal angle sweep on the 2 by 2 array',footnote:'Source elevation 20 degrees. Signal to noise ratio 20 dB. 300 trials at each of nine angles.'});

// 1. Project introduction
{
 const s=pptx.addSlide();s.background={color:C.white};
 text(s,'Find where a 5.8 GHz signal comes from, then aim a beam',.8,.78,8.2,1.3,35,{bold:true});
 text(s,'RIDE beamforming midterm',.84,2.3,6,.45,22,{color:C.gray});
 array(s,9.6,1.4,2,2,.9,.38,'Four antenna elements',3.45);
 bullets(s,['First, estimate the direction of a received signal','Then, steer a transmitted signal toward a chosen direction'],.9,3.55,7.9,20,.78);
 notes(s,['This project is about using several antennas together.','On receive, we estimate where a signal is coming from.','On transmit, we adjust the signals so energy points toward a chosen direction.','The target frequency is 5.8 gigahertz. We have studied the software and simulations. No antenna hardware has been built or measured yet.']);
}
// 2. Receive and transmit split
{
 const s=slide('Beamforming has a receive job and a transmit job','They use the same antenna idea in opposite directions');
 card(s,.85,1.65,5.45,3.65,'Receive: find the direction','Several antennas hear the same signal at slightly different phases. Software compares those differences to estimate azimuth and elevation.',C.teal);
 card(s,7.0,1.65,5.45,3.65,'Transmit: aim the signal','The radio adjusts the phase sent to each antenna. The waves line up in the chosen direction and add together.',C.orange);
 text(s,'So far, most of our detailed results are from receiving. Steering is simulated, but transmit hardware is still future work.',1.0,5.85,11.3,.6,18,{bold:true,align:'center',color:C.gray});
 notes(s,['The receive part asks where the incoming signal is.','The transmit part asks which direction we want the signal to go.','Both depend on phase differences across antennas.','The direction finding tests are more complete. Beam steering has been modeled, but the physical transmitter has not been built or tested.']);
}
// 3. Array options
{
 const s=slide('Our array choices are a line, a 2 by 2, or a 4 by 4','The layout changes which directions we can measure and how narrow the beam is');
 array(s,1.05,1.85,1,4,.5,.23,'ULA\n4 elements',2.65);
 array(s,5.15,1.72,2,2,.60,.35,'2 by 2 grid\n4 elements',2.82);
 array(s,9.55,1.3,4,4,.40,.26,'4 by 4 grid\n16 elements',2.82);
 text(s,'One angle axis',.7,3.45,3.0,.38,18,{bold:true,align:'center'});text(s,'Azimuth and elevation',4.1,3.45,3.9,.38,18,{bold:true,align:'center'});text(s,'Azimuth and elevation',8.75,3.45,3.3,.38,18,{bold:true,align:'center'});
 text(s,'About 26° beamwidth',.7,4.15,3.0,.38,16,{align:'center',color:C.gray});text(s,'About 60° beamwidth',4.1,4.15,3.9,.38,16,{align:'center',color:C.gray});text(s,'About 26° beamwidth',8.75,4.15,3.3,.38,16,{align:'center',color:C.gray});
 text(s,'The 2 by 2 is the starting proof: four elements measure both angles. The 4 by 4 is a larger upgrade.',1.0,5.6,11.3,.65,19,{bold:true,color:C.teal,align:'center'});
 notes(s,['A ULA is a straight line of four antenna elements. It measures angle along one axis.','A 2 by 2 array has four elements in a square, so it can measure azimuth and elevation.','A 4 by 4 array has sixteen elements and is a larger option.','In the simulated azimuth cut, the 2 by 2 main beam is about 60 degrees wide. The four element ULA and the 4 by 4 beam are about 26 degrees wide.','The 2 by 2 is our first proof because it measures two angles with only four elements.']);
}
// 4. Grating lobes and element spacing
{
 const s=slide('Half wavelength spacing helps prevent false beams','At 5.8 GHz, one wavelength is about 51.7 mm. Half is about 25.84 mm.');
 card(s,.78,1.58,5.72,3.88,'At half wavelength','Set neighboring antennas about 25.84 mm apart. This supports a wide scan without an extra main beam.',C.teal);
 card(s,6.82,1.58,5.72,3.88,'When spacing is wider','The array can form another strong beam in a different direction. That extra peak is a grating lobe.',C.orange);
 for(let i=0;i<4;i++){element(s,1.55+i*.75,3.15,.24);element(s,7.58+i*.75,3.15,.24);}
 text(s,'d = λ ÷ 2',1.55,3.72,2.5,.35,17,{bold:true,align:'center',color:C.teal});
 text(s,'d > λ ÷ 2',7.58,3.72,2.5,.35,17,{bold:true,align:'center',color:C.orange});
 s.addShape(pptx.ShapeType.line,{x:1.8,y:2.38,w:.45,h:.73,line:{color:C.teal,width:2,endArrowType:'triangle'}});
 s.addShape(pptx.ShapeType.line,{x:7.8,y:2.38,w:.45,h:.73,line:{color:C.teal,width:2,endArrowType:'triangle'}});
 s.addShape(pptx.ShapeType.line,{x:9.0,y:2.38,w:.55,h:.73,line:{color:C.orange,width:2,endArrowType:'triangle'}});
 text(s,'For scans out to the horizon, use d ≤ λ ÷ 2. A narrower scan can sometimes allow wider spacing.',1.0,5.88,11.3,.62,17,{bold:true,align:'center',color:C.gray});
 notes(s,['Lambda means the length of one radio wave. At 5.8 gigahertz, it is about 51.7 millimeters.','Half a wavelength is about 25.84 millimeters, which is the spacing used in our 2 by 2 baseline.','A grating lobe is an unwanted extra strong beam. A receiver could mistake it for a real direction.','Keeping antennas no farther apart than half a wavelength supports scanning across the full visible range. A narrower scan can sometimes use wider spacing.','Adding more antennas makes the main beam narrower, but does not remove ambiguity caused by spacing that is too wide.']);
}
// 5. Requirements and baseline
{
 const s=slide('The first proof uses one known signal and a 2 by 2 array','These settings match the current simulation baseline');
 array(s,1.05,2.05,2,2,.75,.3,'2 by 2 receive array',3.75);
 bullets(s,['Frequency: 5.8 GHz','Spacing: 25.84 mm, half a wavelength','Input: one signal at a known direction','Output: estimated azimuth and elevation','Receiver: four phase aligned antenna channels'],4.4,1.55,7.8,19,.78);
 notes(s,['We use a 2 by 2 uniform rectangular array as the baseline.','At 5.8 gigahertz, half a wavelength is about 25.84 millimeters.','The first proof uses one simulated source with a known direction.','We compare the estimated azimuth and elevation with the known direction.','A real version must keep the four receive channels aligned in phase.']);
}
// 5. Receive architecture
{
 const s=slide('Receiving turns four antenna signals into one direction estimate','The software needs phase aligned samples from every element');
 text(s,'Incoming signal',.75,2.15,1.8,.45,19,{bold:true,align:'center'});arrow(s,2.55,2.37,.55);
 array(s,3.25,1.8,2,2,.48,.2,'2 by 2 antenna',2.95);arrow(s,4.95,2.37,.55);
 card(s,5.55,1.68,2.15,1.45,'Four channels','One received sample per antenna',C.teal);arrow(s,7.8,2.37,.5);
 card(s,8.35,1.68,2.15,1.45,'MATLAB','Compare phase patterns',C.blue);arrow(s,10.65,2.37,.5);
 card(s,11.18,1.68,1.35,1.45,'Direction','Azimuth\nand elevation',C.orange);
 bullets(s,['The simulation creates the four antenna signals from an ideal source','The algorithms use those samples to find the direction','The radio channels and antenna parts have not been measured'],1.0,4.4,11.1,18,.75);
 notes(s,['The MATLAB software creates four received signals, one for each antenna.','The signals differ slightly in phase because the wave reaches each antenna at a different time.','The algorithms compare that pattern with possible source directions.','The simulation uses ideal antennas and receiver channels. The physical hardware is not part of these results.']);
}
// 6. Algorithm comparison with equations
{
 const s=slide('Each method gives a score to every possible direction','The direction with the strongest score is the estimate');
 const cols=[.72,4.75,8.78];
 const methods=[
  ['Beamscan','P(θ) = aᴴ R̂ a ÷ aᴴ a','Aim at each direction and measure the received power. Pick the strongest.'],
  ['MVDR','P(θ) = 1 ÷ (aᴴ R̂⁻¹ a)','Score each direction while reducing signals from other directions.'],
  ['MUSIC','P(θ) = 1 ÷ (aᴴ Eₙ Eₙᴴ a)','Compare each direction with the noise pattern. A match makes a sharp peak.']
 ];
 methods.forEach((m,i)=>{const x=cols[i];s.addShape(pptx.ShapeType.rect,{x,y:1.55,w:3.82,h:3.65,fill:{color:C.pale},line:{color:C.line,width:1}});s.addShape(pptx.ShapeType.rect,{x,y:1.55,w:.07,h:3.65,fill:{color:[C.blue,C.orange,C.teal][i]},line:{color:[C.blue,C.orange,C.teal][i]}});text(s,m[0],x+.22,1.78,3.35,.42,20,{bold:true,color:[C.blue,C.orange,C.teal][i]});text(s,m[1],x+.22,2.42,3.34,.65,17,{bold:true,align:'center'});text(s,m[2],x+.24,3.3,3.28,1.35,17,{valign:'top'});});
 text(s,'θ is the direction being checked. a is the phase pattern expected across the antennas.',.9,5.52,11.7,.35,15,{color:C.gray,align:'center'});
 text(s,'R̂ describes how the received channels vary together. Eₙ describes the noise part of that pattern.',.9,5.96,11.7,.42,15,{color:C.gray,align:'center'});
 notes(s,['All three methods use the same received samples and test possible directions.','For beamscan, a is the expected antenna phase pattern for a direction. R is the measured correlation between the antenna channels. The score is the received power for that direction.','MVDR uses the inverse of R to reduce directions that do not fit the one it is checking.','MUSIC uses E n, which is the noise part of the correlation pattern. It makes a large score where the direction fits the signal pattern.','The equations are the score each method calculates. The output direction is the angle with the strongest score.']);
}
// 7. Transmit steering
{
 const s=slide('Transmit steering sets phases so waves add toward the target','This is the forward direction of the same phase idea');
 array(s,1.0,2.0,2,2,.72,.28,'Four antenna elements',3.8);
 const bx=[4.0,5.75,7.5,9.25];['Phase 1','Phase 2','Phase 3','Phase 4'].forEach((v,i)=>{card(s,bx[i],1.92,1.45,1.15,v,'Set by the steering command',i%2?C.orange:C.teal);});
 text(s,'The phase settings are chosen together so energy points in the requested direction.',2.6,4.35,8.2,.55,20,{bold:true,align:'center'});
 text(s,'The steering pattern is simulated. No transmit chain has been built or measured.',2.0,5.65,9.3,.45,17,{color:C.gray,align:'center'});
 notes(s,['On transmit, each element sends a copy of the signal with a chosen phase.','The phase settings make the waves add in the requested direction.','The same four element 2 by 2 layout is the hardware concept.','We have simulated beam steering, but we have not built or measured a transmit chain.']);
}
// 8. One source visual
{
 const s=slide('With one clean source, beamscan and MUSIC point to the same place','2 by 2 array, source at azimuth 30°, elevation 20°, 20 dB signal to noise');
 s.addImage({path:path.join(root,'results/ura2x2_spectra_az30_el20_snr20.png'),x:.5,y:1.48,w:8.45,h:3.73});
 card(s,9.25,1.72,3.25,1.25,'White circle','Where the simulated source really is',C.gray);
 card(s,9.25,3.15,3.25,1.25,'Left image','Beamscan spreads the answer over a wider area',C.blue);
 card(s,9.25,4.58,3.25,1.25,'Right image','MUSIC makes a narrower peak at the same place',C.teal);
 notes(s,['The white circle marks the source direction we entered into the simulation.','In the left picture, beamscan has a wider bright region around that point.','In the right picture, MUSIC has a sharper peak at the same source.','This is one clean high signal example. It does not show which method is best in every condition.']);
}
// 9. Two source algorithm comparison from one saved simulation example
{
 const s=slide('Only MUSIC split this 14° pair in one simulated sample','2 by 2 array, 20 dB, 200 snapshots. Gray lines mark the real directions.');
 s.addImage({path:path.join(root,'results/ura2x2_two_source_algorithm_spectra_one_example.png'),x:.48,y:1.45,w:8.15,h:4.56});
 card(s,8.92,1.6,3.55,1.15,'Blue and orange','One wide peak each. The pair blends together.',C.blue);
 card(s,8.92,2.98,3.55,1.15,'Yellow','Two sharp peaks at the gray lines.',C.teal);
 card(s,8.92,4.36,3.55,1.15,'100 trial check','MUSIC found both every time. The other methods did not.',C.orange);
 text(s,'This image is one sample. The score is from 100 runs of the same layout.',.8,6.2,11.8,.38,16,{color:C.gray,align:'center'});
 notes(s,['This graph comes from the 2 by 2 two source simulation. The sources are at azimuth and elevation minus five, minus five and plus five, plus five degrees. Their actual separation is 14.1 degrees.','The curves use the same one set of 200 received samples. Gray dotted lines show the actual source directions.','Blue is beamscan and orange is MVDR. They make one broad response between the sources, so this example does not separate the pair.','Yellow is MUSIC. It makes two peaks at the two source directions.','In the separate 100 trial sweep at this same layout, MUSIC resolved both sources in all trials. Beamscan and MVDR did not resolve them in this test.']);
}
// 9. Angle sweep
{
 const s=slide('Across nine directions, the simulated 2 by 2 error stayed below 0.22°','One source, 20° elevation, 20 dB signal to noise, 300 trials at each direction');
 s.addImage({path:path.join(root,'results/ura2x2-angle-sweep-clean.svg'),x:.55,y:1.45,w:8.05,h:3.52});
 card(s,8.85,1.75,3.65,1.25,'Azimuth','Average error ranged from about 0.10° to 0.21°',C.blue);
 card(s,8.85,3.2,3.65,1.25,'Elevation','Average error stayed near 0.09° to 0.10°',C.orange);
 text(s,'This is an ideal simulation, not measured hardware accuracy.',8.9,5.15,3.5,.75,17,{bold:true,color:C.gray});
 notes(s,['We held source elevation at 20 degrees and tested nine azimuth angles from minus 60 to plus 60 degrees.','Each point uses 300 trials at 20 dB signal to noise ratio.','The azimuth error was about 0.10 to 0.21 degrees. Elevation error was about 0.09 to 0.10 degrees.','This is ideal simulated performance, not a promise for built hardware.']);
}
// 10. Two source resolution
{
 const s=slide('For two signals at the same height, the 4 by 4 resolved far more','Two independent sources, 10° apart, 20 dB, 100 trials');
 text(s,'Two sources at the same elevation',.9,1.55,5.2,.45,19,{bold:true,align:'center'});
 dot(s,1.7,2.35,.24,C.blue);text(s,'Source 1',1.2,2.72,1.3,.3,14,{align:'center'});dot(s,4.7,2.35,.24,C.orange);text(s,'Source 2',4.15,2.72,1.3,.3,14,{align:'center'});
 card(s,.9,3.35,5.2,1.45,'2 by 2 MUSIC','Found both directions in 1 of 100 trials',C.orange);
 card(s,6.9,3.35,5.2,1.45,'4 by 4 MUSIC','Found both directions in 100 of 100 trials',C.teal);
 text(s,'This result depends on the source layout. Diagonal pairs were easier for the 2 by 2.',1.0,5.65,11.4,.5,18,{bold:true,color:C.gray,align:'center'});
 notes(s,['This comparison uses two independent signals at the same elevation, ten degrees apart.','Both tests used a 20 dB signal to noise ratio and 100 trials.','MUSIC on the 2 by 2 found both sources in one trial out of 100. MUSIC on the 4 by 4 found both in all 100 trials.','The 2 by 2 did better with diagonal source pairs. Geometry matters, so this result applies to the same elevation layout.']);
}
// 11. Combined array and algorithm SNR comparison
{
 const s=slide('The 4 by 4 worked at weaker signal levels in this test','Each panel is an array. Each colored line is one method.');
 s.addImage({path:path.join(root,'results/snr-array-algorithm-comparison.svg'),x:.47,y:1.45,w:12.35,h:5.02});
 text(s,'No large misses were seen from minus 5 dB on the ULA, 0 dB on the 2 by 2, and minus 10 dB on the 4 by 4.',.75,6.52,11.9,.4,17,{bold:true,color:C.teal,align:'center'});
 notes(s,['Each small chart is one array: ULA, 2 by 2, and 4 by 4. Each color is one method: beamscan, MVDR, or MUSIC.','The horizontal axis is signal to noise ratio. The vertical axis is the percentage of estimates more than five degrees wrong.','Each point uses 300 trials for that method and signal level.','The first tested level with no large misses was minus five dB for ULA, zero dB for 2 by 2, and minus ten dB for 4 by 4.','These are simulated results, not receiver sensitivity measurements.']);
}
// 12. Multipath
{
 const s=slide('Averaging raised 2 by 2 MUSIC from 13.5% to 98.5% on echo trials','The test used a direct signal plus a same signal reflection; 200 trials');
 text(s,'Share of trials where both paths were found',.9,1.45,11.5,.42,18,{bold:true,align:'center'});
 const bar=(x,y,w,h,pct,color,label,val)=>{text(s,label,x,y-.52,w,.35,16,{bold:true,align:'center'});s.addShape(pptx.ShapeType.rect,{x,y,w,h,fill:{color:C.line},line:{color:C.line}});s.addShape(pptx.ShapeType.rect,{x,y:y+h*(1-pct),w,h:h*pct,fill:{color},line:{color}});text(s,val,x,y+h+.15,w,.35,18,{bold:true,align:'center',color});};
 text(s,'2 by 2 MUSIC',1.0,2.05,4.5,.35,18,{bold:true,align:'center'});bar(1.15,2.8,1.55,2.15,.135,C.orange,'Plain','13.5%');bar(3.65,2.8,1.55,2.15,.985,C.teal,'With forward backward averaging','98.5%');
 text(s,'4 by 4 MUSIC',7.1,2.05,4.5,.35,18,{bold:true,align:'center'});bar(7.25,2.8,1.55,2.15,.96,C.orange,'Plain','96%');bar(9.75,2.8,1.55,2.15,1,C.teal,'With spatial smoothing','100%');
 text(s,'A reflection is a delayed copy of the signal arriving from another direction.',1.0,5.95,11.3,.4,17,{color:C.gray,align:'center'});
 notes(s,['A reflected signal is a copy that arrives later and from a different direction.','In this coherent echo test, plain MUSIC on the 2 by 2 found both paths in 13.5 percent of 200 trials. Forward backward averaging raised this to 98.5 percent.','Plain MUSIC on the 4 by 4 found both in 96 percent of trials. Spatial smoothing raised this to 100 percent.','These are specific simulated conditions. They do not mean the fix will always produce these rates.']);
}
// 13. Hardware architecture options, only 2x2 antenna concept
{
 const s=slide('The hardware concept stays 2 by 2; the steering circuit is still open','Three ways to set the phase before sending');
 array(s,.92,2.1,2,2,.54,.22,'2 by 2 antenna',3.38);
 card(s,3.05,1.55,2.95,3.6,'Switched delay lines','Choose among a few signal delays on each antenna path.\n\nGives a set of beam angles. Needs RF switches and control.',C.teal);
 card(s,6.23,1.55,2.95,3.6,'Phase shifters','Set the phase on each antenna path directly.\n\nOffers finer steering. Needs a phase control for each path.',C.blue);
 card(s,9.41,1.55,2.95,3.6,'Fixed beam network','A Butler style network creates a few preset beams.\n\nSimple beam selection, but only the preset directions.',C.orange);
 text(s,'All three examples use the same four element antenna layout. None has been selected or built.',1.0,5.8,11.4,.6,18,{bold:true,color:C.gray,align:'center'});
 notes(s,['The hardware concept uses four antenna elements in a 2 by 2 layout.','Switched delay lines select among a few delay values to create a set of steering angles.','Phase shifters adjust each path more directly and can offer finer steering, with more control hardware.','A Butler style fixed beam network produces a set of preset beams that can be selected.','These are options to compare. We have not selected or built the transmit hardware.']);
}
// 14. Roadmap
{
 const s=slide('Next, prove the receive idea with a known signal, then choose hardware','The current results point to a manageable first build');
 const steps=[['1','Confirm one signal and scan angles'],['2','Choose the 2 by 2 antenna and radio paths'],['3','Measure phase alignment and calibrate'],['4','Compare real receive results with simulation'],['5','Add and test transmit steering']];
 steps.forEach((it,i)=>{const yy=1.48+i*.88;dot(s,.95,yy+.08,.4,C.teal);text(s,it[0],.95,yy+.07,.4,.38,16,{bold:true,color:C.white,align:'center'});text(s,it[1],1.62,yy,10.6,.52,20,{bold:i===0});});
 notes(s,['First, agree on the one signal demonstration and the scan angles.','Then choose the 2 by 2 antenna and radio paths.','Measure differences between the receive channels and calibrate them.','Compare real receive measurements with the existing simulations.','Add transmit steering after the receive proof is working.']);
}
// 15. Summary
{
 const s=slide('The simulations support a 2 by 2 first proof, with clear limits','What we can say now');
 bullets(s,['A 2 by 2 uses four elements and measures azimuth and elevation','Beamscan, MVDR, and MUSIC were close on clean one signal tests','The 4 by 4 resolved same height source pairs better in this test','Echoes changed which method worked best','No hardware performance has been measured yet'],1.0,1.62,11.2,20,.84);
 text(s,'Next choice: which 2 by 2 transmit steering circuit should we build?',1.0,6.1,11.2,.45,19,{bold:true,color:C.teal,align:'center'});
 notes(s,['The first proof is a four element 2 by 2 array because it gives us both angles with a small number of channels.','The three algorithms performed similarly on a clean single signal.','A larger 4 by 4 grid was better at separating one difficult same height source pair.','Echo tests showed that reflections can change the best method.','All results so far are simulations. The next step is hardware selection and measured validation.']);
}

pptx.writeFile({fileName:path.join(root,'presentations/RIDE_Midterm_Beamforming_Draft.pptx')});
