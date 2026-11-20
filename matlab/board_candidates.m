%% Candidate boards: amplifier, filter and the range each one gives
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
% Ayan Basheer, Dhruv Patel, Mamadou Balde
%
% The 36 m range in the midterm report assumed two PMA3-83LN+ amplifiers
% that are not in our design or budget, a 4 dB board and 2 dBi receive
% antennas (hardware/requirements.md, C1 to C3). This redoes the link with
% the numbers we now have and compares the boards we could actually build.
%
%   board loss   phase shifter (matched layout) + combiner + connectors and cable
%   receive      patch element from the antenna group, 6 dBi (2 dBi shown too)
%   transmit     0 dBm beacon on a 2 dBi dipole
%   amplifier    after the combiner, so one part serves all four antennas
%   filter       after the amplifier, in front of the AD8318
%
% For each board we find the closest and farthest beacon distance where the
% detector reading is usable: no higher than its top end, and at least 10 dB
% above whichever noise is larger, the detector's own floor or the amplified
% thermal noise in the filter band.
%
% Output:  experiments/board-candidates.csv
%          results/board_candidates.png

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);
prm  = ride_params();

%% Numbers we take from our own sims
S  = readtable(fullfile(repo, 'experiments', 'phase-shifter-states-matched.csv'));
W  = readtable(fullfile(repo, 'experiments', 'wilkinson-combiner.csv'));
FD = readtable(fullfile(repo, 'experiments', 'bandpass-filter-designs.csv'));
shifter_db  = max(S.insertion_loss_db);                    % worst state
combiner_db = W.excess_loss_db(W.epsilon_r == 4.4);
conn_db     = 0.6;      % two SMA transitions and 30 cm of RG316 per channel (assumed)
board_db    = shifter_db + combiner_db + conn_db;

%% Link and parts (data sheet values, to confirm on the bench)
p_tx     = 0;           % beacon (dBm)
g_tx     = 2;           % beacon dipole (dBi)
g_rx     = 6;           % patch element (dBi), from the array sims
g_array  = 10*log10(4); % coherent sum of four
margin   = 10;          % dB above the noise
det_top  = -5;          % AD8318 top of its accurate range (dBm), to measure
det_floor= -60;         % AD8318 usable floor (dBm), to measure
lna_g    = 19.2;  lna_nf = 2.2;  lna_bw = 7.5e9;   % PMA3-83LN+
lna_cost = 6;           % each, with bias parts (estimate, to check)

% filter options from bandpass-filter-designs.csv; the 10 percent design
% also gets its EM loss, which is what a printed one will be closer to
f10 = FD(FD.order == 3 & FD.fbw_pct == 10, :);
f15 = FD(FD.order == 3 & FD.fbw_pct == 15, :);
em10 = readtable(fullfile(repo, 'experiments', 'bandpass-filter-em.csv'));
em_extra = em_loss(em10) - f10.il_5800_db;   % what the EM model adds over the circuit model
% the 15 percent design has no EM run yet, so it gets the same extra loss

%            name                          amps  filter loss (dB)            noise bw (Hz)
cand = {
    'A: no amplifier, 10% filter',          0,   em_loss(em10),              f10.noise_bw_mhz * 1e6
    'B: one amplifier, 10% filter',         1,   em_loss(em10),              f10.noise_bw_mhz * 1e6
    'C: one amplifier, 15% filter',         1,   f15.il_5800_db + em_extra,  f15.noise_bw_mhz * 1e6
    'D: two amplifiers, 10% filter',        2,   em_loss(em10),              f10.noise_bw_mhz * 1e6
};

d = logspace(-1, 3, 2000);                                  % 0.1 m to 1 km
fspl = 20*log10(4*pi*d/prm.lambda);
rows = {};  curves = zeros(size(cand, 1), numel(d));
for k = 1:size(cand, 1)
    [name, n_amp, filt_db, bw] = cand{k, :};
    G = n_amp * lna_g;
    p_det = p_tx + g_tx + g_rx + g_array - fspl - board_db + G - filt_db;
    % noise at the detector: thermal noise through the chain, filtered
    if n_amp > 0
        nf_sys = board_db + lna_nf;                         % loss ahead of the first amplifier adds to NF
        n_th   = -174 + 10*log10(bw) + nf_sys + G - filt_db;
    else
        n_th   = -inf;
    end
    floor_db = 10*log10(10^(det_floor/10) + 10^(n_th/10));
    usable = p_det <= det_top & p_det >= floor_db + margin;
    curves(k, :) = p_det;
    rmin = min(d(usable));  rmax = max(d(usable));
    if isempty(rmin), rmin = NaN; rmax = NaN; end
    % 2 dBi receive antennas instead, everything else the same
    p2 = p_det - (g_rx - 2);
    u2 = p2 <= det_top & p2 >= floor_db + margin;
    rmax2 = max([d(u2) NaN]);
    rows(end+1, :) = {name, n_amp, filt_db, board_db, floor_db, rmin, rmax, rmax2, ...
                      64.38 + n_amp * lna_cost}; %#ok<SAGROW>
end
T = cell2table(rows, 'VariableNames', {'board', 'amplifiers', 'filter_loss_db', 'board_loss_db', ...
    'noise_at_detector_dbm', 'closest_m', 'farthest_m', 'farthest_2dbi_rx_m', 'cost_usd'});
writetable(T, fullfile(repo, 'experiments', 'board-candidates.csv'));
fprintf('Board loss: shifter %.2f + combiner %.2f + connectors %.2f = %.2f dB\n', ...
        shifter_db, combiner_db, conn_db, board_db);
disp(T(:, [1 2 6 7 8 9]));

%% Plot
fig = figure('Color', 'w', 'Position', [100 100 900 480]);
theme(fig, 'light');
ax = axes(fig); hold(ax, 'on');
semilogx(ax, d, curves.', 'LineWidth', 1.6);
set(ax, 'XScale', 'log');
yregion(ax, det_floor + margin, det_top, 'FaceColor', [0.3 0.75 0.93], 'FaceAlpha', 0.12);
yline(ax, det_top, 'k:', 'detector top');  yline(ax, det_floor + margin, 'k:', 'detector floor + 10 dB');
grid(ax, 'on'); xlabel(ax, 'beacon distance (m)'); ylabel(ax, 'power at the detector (dBm)');
ylim(ax, [-90 30]);
legend(ax, cand(:, 1), 'Location', 'southwest');
title(ax, sprintf('0 dBm beacon, %g dBi patches, board loss %.1f dB', g_rx, board_db));
exportgraphics(fig, fullfile(repo, 'results', 'board_candidates.png'), 'Resolution', 200);

%% ------------------------------------------------------------------------
function L = em_loss(em)
% EM loss of the printed 10 percent filter at 5.8 GHz
[~, i] = min(abs(em.freq_ghz - 5.8));
L = -em.s21_db(i);
end
