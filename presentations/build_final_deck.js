// Final presentation: recap, then each MATLAB result, the PCB, what we learned, next steps.
// Build:  NODE_PATH=<folder with pptxgenjs and sharp> node presentations/build_final_deck.js
// Figures come from results/. UT Dallas colors from brand.utdallas.edu (orange e87500, green 154734).
const pptxgen = require('pptxgenjs');
const path = require('path');
const sharp = require('sharp');

const ROOT = path.join(__dirname, '..');
const OUT = path.join(__dirname, 'RIDE_Final_Presentation.pptx');
const UTD_GREEN = '154734', UTD_ORANGE = 'E87500';
const INK = '1F2933', GREY = '5F6B76', LINE = 'C5CDD4', BOX = 'F1F3F5';

const pres = new pptxgen();
pres.layout = 'LAYOUT_WIDE'; // 13.333 x 7.5
pres.title = 'Direction finding and beam steering at 5.8 GHz';
pres.author = 'Ayan Basheer, Dhruv Patel, Mamadou Balde';
pres.theme = { headFontFace: 'Calibri', bodyFontFace: 'Calibri', lang: 'en-US' };

pres.defineSlideMaster({
  title: 'UTD',
  background: { color: 'FFFFFF' },
  objects: [
    { rect: { x: 0, y: 0, w: 13.333, h: 0.95, fill: { color: UTD_GREEN }, line: { color: UTD_GREEN } } },
    { rect: { x: 0, y: 0.95, w: 13.333, h: 0.07, fill: { color: UTD_ORANGE }, line: { color: UTD_ORANGE } } },
    { placeholder: { options: { name: 'title', type: 'title', x: 0.6, y: 0.12, w: 12.1, h: 0.72, fontSize: 28, bold: true, color: 'FFFFFF', align: 'left', valign: 'middle', margin: 0 }, text: '' } },
  ],
});

function slide(title) {
  const s = pres.addSlide({ masterName: 'UTD' });
  s.addText(title, { placeholder: 'title' });
  return s;
}
function bullets(s, items, o) {
  s.addText(items.map((t, i) => ({ text: t, options: { bullet: true, breakLine: i < items.length - 1 } })),
    Object.assign({ isTextBox: true, margin: 0, fontSize: 16, color: INK, valign: 'top', paraSpaceAfter: 8 }, o));
}
function text(s, t, o) {
  s.addText(t, Object.assign({ isTextBox: true, margin: 0, fontSize: 16, color: INK, valign: 'top' }, o));
}
async function aspect(file) {
  const m = await sharp(path.join(ROOT, 'results', file)).metadata();
  return m.width / m.height;
}

// MATLAB figure plus a few bullets. Wide figures go full width with the bullets below.
async function figSlide(title, file, alt, points, notes) {
  const s = slide(title);
  const a = await aspect(file);
  if (a > 2.2) {
    let w = 12.1, h = w / a;
    if (h > 3.7) { h = 3.7; w = h * a; }
    s.addImage({ path: path.join(ROOT, 'results', file), x: 0.6 + (12.1 - w) / 2, y: 1.3, w, h, altText: alt });
    bullets(s, points, { x: 0.6, y: 1.3 + h + 0.3, w: 12.1, h: 7.1 - (1.3 + h + 0.3), fontSize: 16 });
  } else {
    let w = 8.2, h = w / a;
    if (h > 5.7) { h = 5.7; w = h * a; }
    s.addImage({ path: path.join(ROOT, 'results', file), x: 0.6, y: 1.35, w, h, altText: alt });
    const x = 0.6 + w + 0.4;
    bullets(s, points, { x, y: 1.5, w: 12.7 - x, h: 5.4, fontSize: 16 });
  }
  if (notes) s.addNotes(notes);
  return s;
}

(async () => {
  // ---------------------------------------------------------------- recap 1
  {
    const s = slide('Direction finding and beam steering at 5.8 GHz');
    text(s, 'Ayan Basheer, Dhruv Patel, Mamadou Balde  ·  RIDE ECS 2192  ·  December 7, 2026', { x: 0.6, y: 1.35, w: 12.1, h: 0.4, fontSize: 16, color: GREY });
    text(s, 'Goal', { x: 0.6, y: 2.2, w: 7, h: 0.4, fontSize: 18, bold: true, color: UTD_GREEN });
    bullets(s, [
      'Find the direction of a 5.8 GHz transmitter (azimuth and elevation)',
      'Steer a beam back toward it',
      '2×2 antenna array with 25.8 mm spacing, $100 budget',
      'One AD8318 power detector instead of four receivers',
    ], { x: 0.6, y: 2.75, w: 7.4, h: 3.5, fontSize: 18 });
    for (let r = 0; r < 2; r++) for (let c = 0; c < 2; c++)
      s.addShape(pres.ShapeType.rect, { x: 9.4 + c * 1.3, y: 2.6 + r * 1.3, w: 0.8, h: 0.8, fill: { color: BOX }, line: { color: INK, width: 1 } });
    text(s, '2×2 array, 25.8 mm', { x: 9.0, y: 5.25, w: 2.9, h: 0.35, fontSize: 14, color: GREY, align: 'center' });
    s.addNotes([
      'Hi everyone. We\'re Ayan, Dhruv and Mamadou, and our project is direction finding and beam steering at 5.8 GHz.',
      'The goal has two parts. First, a transmitter somewhere in front of us is sending a 5.8 GHz signal, and we want to find which direction it\'s coming from, both left-right and up-down. Second, once we know the direction, we want to point a beam back at it.',
      'We used four antennas in a 2 by 2 grid, spaced 25.8 millimeters apart, which is half a wavelength at 5.8 GHz. The budget was 100 dollars.',
      'The main constraint is the last bullet. A normal direction-finding system has a full radio receiver behind every antenna. We have one power detector for all four antennas. A lot of what we\'ll show is about working around that.',
    ].join('\n\n'));
  }

  // ---------------------------------------------------------------- recap 2
  {
    const s = slide('System overview');
    // Hardware block diagram
    const box = (x, y, w, h, t, o = {}) => {
      s.addShape(pres.ShapeType.rect, { x, y, w, h, fill: { color: o.fill || BOX }, line: { color: o.line || LINE, width: 1 } });
      text(s, t, { x: x + 0.05, y, w: w - 0.1, h, fontSize: o.fontSize || 13, align: 'center', valign: 'middle', bold: !!o.bold, color: o.color || INK });
    };
    const wire = (x1, y1, x2, y2, o = {}) => {
      s.addShape(pres.ShapeType.line, {
        x: Math.min(x1, x2), y: Math.min(y1, y2), w: Math.abs(x2 - x1), h: Math.abs(y2 - y1),
        flipV: (x2 - x1) * (y2 - y1) < 0,
        line: Object.assign({ color: GREY, width: 1.5 }, o),
      });
    };
    const rowY = [1.35, 2.1, 2.85, 3.6], rowH = 0.5, mid = y => y + rowH / 2;
    const cA = 2.725; // centre line of the combined path
    rowY.forEach((y, i) => {
      s.addShape(pres.ShapeType.rect, { x: 0.65, y: y + 0.07, w: 0.36, h: 0.36, fill: { color: UTD_ORANGE }, line: { color: UTD_ORANGE } });
      text(s, 'A' + (i + 1), { x: 0.6, y, w: 0.46, h: rowH, fontSize: 11, bold: true, color: 'FFFFFF', align: 'center', valign: 'middle' });
      wire(1.01, mid(y), 1.5, mid(y), { endArrowType: 'triangle' });
      box(1.5, y, 2.0, rowH, i === 0 ? '2-bit phase shifter (ref.)' : '2-bit phase shifter');
    });
    const w1 = [(mid(rowY[0]) + mid(rowY[1])) / 2, (mid(rowY[2]) + mid(rowY[3])) / 2];
    w1.forEach((c, k) => {
      wire(3.5, mid(rowY[2 * k]), 4.1, c - 0.12);
      wire(3.5, mid(rowY[2 * k + 1]), 4.1, c + 0.12);
      box(4.1, c - 0.3, 1.45, 0.6, 'Wilkinson');
      wire(5.55, c, 6.05, cA + (k ? 0.12 : -0.12));
    });
    box(6.05, cA - 0.3, 1.45, 0.6, 'Wilkinson');
    const chain = [[7.9, 1.2, 'Amplifier'], [9.4, 1.35, 'Bandpass filter'], [11.05, 1.65, 'AD8318 power detector']];
    let prev = 7.5;
    chain.forEach(([x, w, t]) => { wire(prev, cA, x, cA, { endArrowType: 'triangle' }); box(x, cA - 0.3, w, 0.6, t, x > 11 ? { fill: 'FDEBD9', line: UTD_ORANGE } : {}); prev = x + w; });
    // detector -> STM32 -> laptop
    box(11.05, 3.85, 1.65, 0.6, 'STM32\nNucleo-F446RE', { fontSize: 12, fill: 'E3ECE7', line: UTD_GREEN });
    wire(11.875, cA + 0.3, 11.875, 3.85, { endArrowType: 'triangle' });
    text(s, 'voltage to ADC', { x: 11.95, y: 3.2, w: 1.3, h: 0.3, fontSize: 10, color: GREY });
    box(8.55, 3.85, 1.75, 0.6, 'Laptop (MATLAB)');
    wire(11.05, 4.15, 10.3, 4.15, { beginArrowType: 'triangle', endArrowType: 'triangle' });
    text(s, 'USB serial', { x: 10.25, y: 4.5, w: 0.85, h: 0.3, fontSize: 10, color: GREY, align: 'center' });
    // control lines back to the switches
    wire(11.875, 4.45, 11.875, 4.75, { dashType: 'dash' });
    wire(2.5, 4.75, 11.875, 4.75, { dashType: 'dash' });
    wire(2.5, rowY[3] + rowH, 2.5, 4.75, { dashType: 'dash', beginArrowType: 'triangle' });
    text(s, '16 switch control lines (GPIO)', { x: 4.2, y: 4.8, w: 3.4, h: 0.3, fontSize: 11, color: GREY });
    bullets(s, [
      'Each phase shifter has 4 states (0°, 90°, 180°, 270°). Antenna 1 stays at 0°, so there are 4 × 4 × 4 = 64 settings.',
      'The combiner adds the four signals and the detector measures only their total power.',
      'The STM32 sets the switches and reads the detector at each setting. MATLAB rebuilds R from the 64 readings, runs MUSIC, and picks the setting closest to the direction found.',
    ], { x: 0.6, y: 5.3, w: 12.1, h: 1.9, fontSize: 16, paraSpaceAfter: 6 });
    s.addNotes([
      'Here\'s the signal path from left to right.',
      'Each antenna goes into a 2-bit phase shifter, which can delay its signal by 0, 90, 180 or 270 degrees. We keep antenna 1 at 0 as the reference, so the other three give 4 times 4 times 4, which is 64 different settings.',
      'The Wilkinson combiner adds the four signals into one. That goes through an amplifier and a bandpass filter into the AD8318, which is a power detector. It only tells us how much power there is. It can\'t see phase.',
      'The STM32 microcontroller flips the switches through all 64 settings and reads the detector at each one.',
      'Then MATLAB takes those 64 numbers, rebuilds the covariance matrix that four receivers would have measured, and runs MUSIC on it to get the direction. Finally it picks the switch setting that points closest to that direction.',
    ].join('\n\n'));
  }

  // ---------------------------------------------------------------- MATLAB results
  await figSlide('Antenna spacing', 'ura2x2_grating_lobes_pattern_cut.png',
    'Array response for spacings of 0.5, 0.6, 0.75 and 1.0 wavelength, steered to 30 degrees',
    [
      'Half-wavelength spacing (25.8 mm, blue) gives one main beam at the steering angle.',
      'Larger spacing adds grating lobes. At 1.0 λ (purple) there is a second full-height peak at −30°.',
      'The array can\'t tell a grating lobe from the real signal, so we used 25.8 mm.',
    ],
    [
      'First design question: how far apart should the antennas be?',
      'This plot shows the array\'s response when we steer the beam to 30 degrees, for four different spacings.',
      'At half a wavelength, the blue line, there\'s one main beam right where we steered it.',
      'As the spacing grows, a second peak shows up on the other side. At one full wavelength, the purple line, there\'s a second peak at minus 30 degrees that\'s just as tall as the real one. That\'s called a grating lobe.',
      'The array has no way to tell the grating lobe from the real signal, so it could point the wrong way. That\'s why we used half a wavelength, 25.8 millimeters.',
    ].join('\n\n'));

  await figSlide('Beamscan vs MUSIC on the 2×2', 'ura2x2_spectra_az30_el20_snr20.png',
    'Beamscan map with a wide peak and MUSIC map with a narrow peak at the source',
    [
      'With four antennas the beam is about 60° wide.',
      'MUSIC on the same data gives a narrow peak at the source.',
      'MUSIC error at 20 dB SNR is about 0.15°.',
    ],
    [
      'Next, how well can four antennas find a direction?',
      'Both maps use the same simulated data: one source at 30 degrees azimuth and 20 degrees elevation, marked by the white circle. Bright means strong.',
      'On the left is a plain beam scan. With only four antennas the beam is about 60 degrees wide, so you get a big bright blob. You can tell roughly where the source is, but not precisely.',
      'On the right is MUSIC on the same data. It gives one sharp point right on the source. At 20 dB signal-to-noise the error is about 0.15 degrees.',
    ].join('\n\n'));

  await figSlide('Two sources at once', 'method_comparison_resolution.png',
    'Fraction of trials where beamforming, MVDR and MUSIC separate two sources, versus separation, at 0, 10 and 20 dB SNR',
    [
      'Fraction of trials where each method finds both sources, against the angle between them.',
      'At 20 dB SNR, MUSIC resolves sources about 10° apart, MVDR needs about 20°, and beamforming about 80°.',
      'We picked MUSIC.',
    ],
    [
      'We compared three methods: plain beamforming, MVDR and MUSIC.',
      'Here there are two transmitters at the same time. The x-axis is how far apart they are, and the y-axis is the fraction of trials where the method found both of them. The three panels are three noise levels.',
      'Look at the right panel, 20 dB. MUSIC, in yellow, separates the two sources once they\'re about 10 degrees apart. MVDR, in orange, needs about 20 degrees. Plain beamforming, in blue, needs about 80.',
      'So MUSIC is clearly the best fit for a small array, and that\'s what we used for the rest of the project.',
    ].join('\n\n'));

  await figSlide('2-bit phase shifter (FR-4, 1.6 mm)', 'phase_shifter_sparams.png',
    'Phase, insertion loss and return loss of the four phase-shifter states from 5 to 6.6 GHz',
    [
      'Two switched delay lines, 90° and 180°, give four phase states.',
      'At 5.8 GHz all states are within 3.5° of target, with 2.7 to 3.5 dB loss.',
      'S11 for the 90° and 270° states is about −8 dB, short of the −10 dB target.',
    ],
    [
      'Now the hardware, starting with the phase shifter.',
      'It\'s a switched-line design. RF switches choose between a short path and a longer path. One extra line adds 90 degrees and the other adds 180, so together they give 0, 90, 180 and 270.',
      'The left plot is the phase of each state across frequency. The gray band is our 5.8 GHz band. All four states land within 3.5 degrees of where they should be.',
      'The middle plot is the loss through the shifter, about 2.7 to 3.5 dB, mostly from the switches.',
      'The right plot is how much signal reflects back. The 90 and 270 degree states sit around minus 8 dB, a bit short of our minus 10 dB target. This was simulated on FR-4, 1.6 millimeters thick.',
    ].join('\n\n'));

  await figSlide('Phase shifter with layout traces', 'phase_shifter_layout.png',
    'Phase error, loss and return loss of four layout versions of one phase-shifter channel',
    [
      'This version adds the narrow traces from the delay lines to the switch pads.',
      'The first layout (orange) had about 70° phase error and 23 to 29 dB loss.',
      'Layout D (purple) uses 0.3 mm traces and 2 capacitors. Phase error is within 3.5° and loss is 4.1 to 4.5 dB. S11 is still about −6.5 dB.',
    ],
    [
      'The last slide was the ideal circuit. This one adds the real traces from the board layout, specifically the thin traces that connect the delay lines to the tiny switch pads.',
      'The orange bars are the layout as we first drew it. The phase was off by about 70 degrees and the loss was over 20 dB, which would have made the board useless. Those short, thin traces were the cause.',
      'We tried two fixes. Version D, in purple, uses 0.3 millimeter traces and two capacitors. That brings the phase back within 3.5 degrees and the loss down to about 4 to 4.5 dB.',
      'The reflection is still around minus 6.5 dB, so that\'s the part we would keep improving. The main point is that at 5.8 GHz a few millimeters of trace can change everything.',
    ].join('\n\n'));

  await figSlide('Wilkinson combiner', 'wilkinson_combiner.png',
    'Input-to-output loss, match and isolation of the four-way Wilkinson combiner',
    [
      'Three 2-way Wilkinsons combine the four channels.',
      'Each input reaches the output at −6.5 dB, about 0.5 dB worse than the ideal −6.02 dB.',
      'Isolation between channels is better than 22 dB.',
    ],
    [
      'After the phase shifters, the four signals have to be added together. We used three 2-way Wilkinson combiners in a tree: two combine pairs of antennas, and the third combines the two pairs.',
      'Each Wilkinson has two quarter-wave arms at 70.7 ohms and a 100 ohm resistor between them.',
      'On the left, each input reaches the output at about minus 6.5 dB. A perfect 4-way combiner would be minus 6.02, so we lose about half a dB in the board.',
      'On the right, the channels are isolated from each other by more than 22 dB. That matters because when one phase shifter switches, it shouldn\'t disturb the others.',
    ].join('\n\n'));

  await figSlide('Bandpass filter', 'bandpass_filter_response.png',
    'Bandpass response for 3 and 5 resonators at 5 to 20 percent bandwidth',
    [
      'The AD8318 responds from 1 MHz to 8 GHz, so without a filter it also picks up 2.4 GHz Wi-Fi.',
      'We chose 3 resonators with 10% bandwidth (orange, left). It has 2.7 dB loss and 71 dB rejection at 2.4 GHz.',
      'Narrower filters or more resonators add a lot of loss on FR-4.',
    ],
    [
      'The AD8318 detector responds to anything from 1 MHz to 8 GHz. Without a filter it would also measure 2.4 GHz Wi-Fi and give us wrong readings, so we need a bandpass filter in front of it.',
      'These plots show filter designs with 3 resonators on the left and 5 on the right, at different bandwidths. The gray band is 5.8 GHz and the dotted lines mark Wi-Fi.',
      'We chose 3 resonators with 10 percent bandwidth, the orange curve on the left. It loses about 2.7 dB at 5.8 GHz and cuts 2.4 GHz Wi-Fi by 71 dB.',
      'You can see the tradeoff: narrower filters or more resonators reject more, but on FR-4 they lose a lot more signal. Five resonators at 5 percent loses over 10 dB.',
    ].join('\n\n'));

  // ---------------------------------------------------------------- PCB
  {
    const s = slide('PCB layout');
    s.addShape(pres.ShapeType.rect, { x: 0.6, y: 1.35, w: 12.1, h: 5.2, fill: { color: BOX }, line: { color: LINE, width: 1, dashType: 'dash' } });
    text(s, 'PCB layout image (Ayan)', { x: 0.6, y: 3.6, w: 12.1, h: 0.6, fontSize: 18, color: GREY, align: 'center', valign: 'middle' });
    text(s, 'FR-4, 1.6 mm. Line widths and lengths in the schematic come from the simulations. The board was not fabricated because the lab has no PCB fabrication.', { x: 0.6, y: 6.7, w: 12.1, h: 0.5, fontSize: 14, color: GREY });
    s.addNotes([
      'Ayan: This is the PCB layout that puts all of those pieces on one board.',
      'Walk through it: the four antenna inputs and their phase shifters, the Wilkinson combiner tree, the amplifier, filter and detector path, and the control header that connects to the STM32. There are also small test sections, called coupons, for checking the phase shifter, filter, a plain line and one Wilkinson on their own.',
      'The schematic was generated by a script from the simulations, so every line width and length on the board matches what we simulated.',
      'The board is on FR-4, 1.6 millimeters. We weren\'t able to fabricate it, because the lab doesn\'t have PCB fabrication.',
    ].join('\n\n'));
  }

  // ---------------------------------------------------------------- rebuilding R, then MUSIC
  {
    const s = slide('How one detector gets to MUSIC');
    const box = (x, y, w, h, t, o = {}) => {
      s.addShape(pres.ShapeType.rect, { x, y, w, h, fill: { color: o.fill || BOX }, line: { color: o.line || LINE, width: 1 } });
      text(s, t, { x: x + 0.08, y, w: w - 0.16, h, fontSize: o.fontSize || 14, align: 'center', valign: 'middle', color: INK });
    };
    const arrow = (x1, x2, y) => s.addShape(pres.ShapeType.line, { x: x1, y, w: x2 - x1, h: 0, line: { color: GREY, width: 1.5, endArrowType: 'triangle' } });
    const bw = 1.95, gap = 0.4, xs = [0, 1, 2, 3].map(i => 0.6 + i * (bw + gap));

    // Step 1: rebuild R
    text(s, '1. Rebuild R from power readings', { x: 0.6, y: 1.25, w: 8, h: 0.4, fontSize: 18, bold: true, color: UTD_GREEN });
    const y1 = 1.8, h1 = 1.5;
    const row1 = [
      'Pick a switch setting w\n(phase of each shifter: 0°, 90°, 180° or 270°)',
      'Detector reads one number\np = wᴴRw',
      'Repeat for all 64 settings\n64 readings = 64 equations',
      'Least squares\nsolve for R',
    ];
    row1.forEach((t, i) => { box(xs[i], y1, bw, h1, t); if (i) arrow(xs[i - 1] + bw, xs[i], y1 + h1 / 2); });
    arrow(xs[3] + bw, 10.2, y1 + h1 / 2);

    // R as a 4x4 grid: diagonal vs off-diagonal
    const c = 0.42, mx = 10.3, my = 1.7;
    text(s, 'R (4×4)', { x: mx, y: my - 0.05 - 0.35, w: 4 * c, h: 0.35, fontSize: 13, bold: true, align: 'center', color: INK });
    for (let r = 0; r < 4; r++) for (let k = 0; k < 4; k++)
      s.addShape(pres.ShapeType.rect, { x: mx + k * c, y: my + r * c, w: c, h: c,
        fill: { color: r === k ? 'FDEBD9' : 'E3ECE7' }, line: { color: 'FFFFFF', width: 1.5 } });
    const key = (y, fill, t) => {
      s.addShape(pres.ShapeType.rect, { x: 9.75, y: y + 0.05, w: 0.22, h: 0.22, fill: { color: fill }, line: { color: LINE, width: 0.75 } });
      text(s, t, { x: 10.05, y, w: 2.75, h: 0.55, fontSize: 11, color: INK });
    };
    key(3.5, 'FDEBD9', 'Diagonal: power at each antenna. Only their sum shows up (1 unknown).');
    key(4.05, 'E3ECE7', 'Off-diagonal: phase between each pair of antennas. 6 pairs (12 unknowns).');

    // Step 2: MUSIC on R
    text(s, '2. MUSIC on the rebuilt R', { x: 0.6, y: 4.55, w: 8, h: 0.4, fontSize: 18, bold: true, color: UTD_GREEN });
    const y2 = 5.05, h2 = 1.3;
    const row2 = [
      'Rebuilt R\n13 unknowns from 64 readings',
      'Eigenvectors of R\n1 signal + 3 noise',
      'Score every direction\n1 / |Eₙᴴa|²',
      'Highest peak = direction\n(azimuth, elevation)',
    ];
    row2.forEach((t, i) => { box(xs[i], y2, bw, h2, t, i === 3 ? { fill: 'FDEBD9', line: UTD_ORANGE } : {}); if (i) arrow(xs[i - 1] + bw, xs[i], y2 + h2 / 2); });
    text(s, 'a = steering vector for one direction. Eₙ = the 3 noise eigenvectors. At the true direction a is at right angles to the noise part, so the score spikes.',
      { x: 9.75, y: 5.05, w: 3.0, h: 1.6, fontSize: 12, color: GREY });
    text(s, 'The detector never measures phase directly. The phase differences between antennas end up in the off-diagonal entries of R, and MUSIC reads the direction from them.',
      { x: 0.6, y: 6.6, w: 12.1, h: 0.6, fontSize: 15, color: INK });
    s.addNotes([
      'This slide is the core of the project, so we\'ll go through it slowly.',
      'MUSIC normally needs a matrix called R, the covariance matrix. It\'s 4 by 4 because we have four antennas. A normal system with four receivers measures R directly. We only have one power detector, so we have to rebuild R a different way. That\'s the top row.',
      'Step one: we pick a switch setting. w is just the list of phases the four shifters are set to.',
      'Step two: the detector gives us one number, the power p. The math says p equals w-Hermitian times R times w. We chose w, so we know it. The only unknown is R. And that equation is linear in R, so each reading gives us one linear equation.',
      'Step three: we do that for all 64 settings, so we get 64 equations.',
      'Step four: we solve them with least squares and get R back.',
      'On the right is what R looks like. The orange diagonal is the power at each antenna. Since every antenna always goes through the combiner, the detector only sees their total, so that\'s 1 unknown. The green off-diagonal entries are the important ones. They hold the phase difference between each pair of antennas, which is exactly what tells you the direction. There are 6 pairs, each a complex number, so 12 unknowns. That\'s 13 unknowns total, and we have 64 readings, so the system is well over-determined.',
      'The bottom row is MUSIC, and it\'s the same as it would be with four receivers. We take the eigenvectors of R. With one source, one eigenvector belongs to the signal and the other three are noise.',
      'Then for every direction we try, we build the steering vector a, which is the phase pattern a signal from that direction would make across the four antennas. At the true direction, a is at right angles to the three noise eigenvectors, so the score one over the length of E-n-Hermitian a squared blows up. That spike is the peak you saw on the MUSIC map earlier.',
      'So the key point is in the bottom line. The detector never measures phase. But by changing the phase shifters and watching how the power changes, we recover the phase relationships inside R, and MUSIC takes it from there.',
    ].join('\n\n'));
  }

  // ---------------------------------------------------------------- one detector
  await figSlide('Direction finding with one power detector', 'power_only_snr.png',
    'Angle error versus SNR for four receivers and for one power detector, with a noise-like and a steady beacon',
    [
      'Each reading is p = wᴴRw, which is linear in R. With 64 readings we solve for R and run MUSIC on it.',
      'Black line: choosing the loudest of the 64 settings. The error stays near 11°.',
      'Dashed lines: our method. It tracks the four-receiver curves and reaches 0.02° at 30 dB with a steady tone (right).',
      'It needs 64 readings per estimate. With a noise-like beacon (left) the error levels off at about 0.6°.',
    ],
    [
      'This is the main result of the project: doing direction finding with only one power detector.',
      'The idea is in the first bullet. When the switches are at some setting w, the detector reads p equals w-Hermitian R w. We choose w, so we know it, and R is the unknown matrix that MUSIC needs. That equation is linear in R, so every reading gives one equation. With 64 readings we can solve for R, and then run MUSIC as if we had four receivers.',
      'The plot shows angle error against signal-to-noise ratio, on a log scale. Solid lines are four full receivers. Dashed lines are our one-detector method.',
      'The black dotted line is the simple approach: just pick whichever of the 64 settings is loudest. It\'s stuck around 11 degrees no matter how strong the signal gets.',
      'Our dashed lines follow the four-receiver curves. With a steady tone, on the right, it gets down to 0.02 degrees at 30 dB.',
      'There are two costs. It needs 64 readings for every estimate, so it\'s slower than four receivers. And if the beacon is noise-like, on the left, its power changes between readings, so the error levels off around 0.6 degrees. A steady tone avoids that.',
      'All of this uses the simulated phase shifter states from our design, including their errors.',
    ].join('\n\n'));

  await figSlide('Find and steer', 'find_then_steer_example.png',
    'MUSIC spectrum from one detector, and the chosen 2-bit beam next to an ideal phase shifter',
    [
      'Take 64 readings, rebuild R, run MUSIC (left), then choose the setting that points closest to the result (right).',
      'On average the beam on the target is 0.77 dB below an ideal phase shifter. The best possible 2-bit setting gives the same 0.77 dB.',
      'Worst case over 50 simulated boards with random errors: 1.98 dB.',
    ],
    [
      'Finally, the whole loop together, finding and then steering.',
      'On the left, the board takes its 64 readings, rebuilds R, and MUSIC finds the beacon. The peak lands right on the dotted beacon line at 25 degrees.',
      'On the right, it picks which of the 64 switch settings points closest to that direction. The orange line is the beam we get. The gray dashed line is what a perfect, continuous phase shifter would give.',
      'We ran this for targets from minus 60 to plus 60 degrees, on 50 simulated boards each with random errors in every path. On average our beam on the target is 0.77 dB below the perfect one.',
      'The best possible 2-bit setting also gives 0.77 dB. So the system always finds the right setting, and the small loss comes only from having 2 bits of phase. The worst board was about 2 dB.',
    ].join('\n\n'));

  // ---------------------------------------------------------------- learned
  {
    const s = slide('What we learned');
    bullets(s, [
      'MUSIC gets sub-degree accuracy from a 2×2 array even though its beam is about 60° wide.',
      'One power detector works if the phase shifters have 2 bits. With 1 bit (0° and 180°), a source and its mirror image give the same readings.',
      'Trace details matter at 5.8 GHz. Our first phase shifter layout was off by 70°.',
      'FR-4 loss limited the filter design and added loss to the phase shifters.',
      'We could not measure anything because the lab cannot fabricate two-layer boards.',
    ], { x: 0.6, y: 1.5, w: 12.1, h: 5.5, fontSize: 18, paraSpaceAfter: 14 });
    s.addNotes([
      'To wrap up, here is what we took away from the project.',
      'First, a 2x2 array can\'t make a sharp beam. The beam is about 60 degrees wide. But MUSIC still finds the direction to a fraction of a degree, because it uses the structure of the data and not just the beam shape.',
      'Second, one power detector is enough, as long as the phase shifters have at least 2 bits. With only 0 and 180 degrees, a source on the left and its mirror image on the right give exactly the same readings, so you can\'t tell them apart. The 90 degree state fixes that.',
      'Third, at 5.8 GHz small layout details matter. Our first phase shifter layout was off by 70 degrees just because of the short traces going to the switch pads.',
      'Fourth, FR-4 is lossy at this frequency, and that loss set the size of our filter and added loss to the phase shifters.',
      'Last, everything we showed is simulation. The lab can\'t fabricate two-layer boards, so we couldn\'t build and measure it this semester.',
      'Thank you. We\'re happy to take questions.',
    ].join('\n\n'));
  }

  await pres.writeFile({ fileName: OUT });
  console.log('wrote', OUT);
})().catch(e => { console.error(e); process.exit(1); });
