%% The 4 into 1 combiner: three 2 way Wilkinsons on FR 4
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
% Ayan Basheer, Dhruv Patel, Mamadou Balde
%
% The four phase shifter outputs have to be added into one line for the
% detector (hardware/requirements.md, R9). A 2 way Wilkinson is two quarter
% wave 70.7 ohm lines and a 100 ohm resistor between their ends. Two of them
% feed a third, so the tree has two levels.
%
% Questions:
%   1. What does it lose on top of the ideal split? This is the number the
%      board loss budget (R7, conflict C3) was missing.
%   2. How well are the four inputs isolated from each other, and how well
%      matched is every port?
%   3. How much does that move if FR 4 is 4.2 or 4.7 instead of 4.4?
%
% Circuit model from RF Toolbox. It leaves out the T junction, the bends and
% the resistor pads, so the EM check later will read somewhat worse.
%
% Output:  experiments/wilkinson-combiner.csv
%          results/wilkinson_combiner.png

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);
prm  = ride_params();

h = 1.6e-3;  t_cu = 35e-6;  tand = 0.02;  sigma_cu = 5.8e7;
f0   = prm.f;
f    = linspace(5.3e9, 6.3e9, 101);
band = [5.725e9 5.875e9];
inb  = f >= band(1) & f <= band(2);
L_link = 10e-3;          % 50 ohm trace from each first level output to the second level
er_list = [4.2 4.4 4.7];

rows = {};
for er = er_list
    % Widths and the quarter wave length are drawn for 4.4; the board may differ
    w50  = width_for(50, 4.4, h, t_cu, f0);
    w707 = width_for(70.71, 4.4, h, t_cu, f0);
    Lq   = quarter_wave(w707, 4.4, h, t_cu, f0);
    ln50  = @(L) txlineMicrostrip('Width', w50,  'Height', h, 'Thickness', t_cu, 'EpsilonR', er, ...
                                  'LossTangent', tand, 'SigmaCond', sigma_cu, 'LineLength', L);
    ln707 = @(L) txlineMicrostrip('Width', w707, 'Height', h, 'Thickness', t_cu, 'EpsilonR', er, ...
                                  'LossTangent', tand, 'SigmaCond', sigma_cu, 'LineLength', L);

    % Nodes: 1 common output, 2..5 the four inputs
    c = circuit('combiner');
    wilk(c, 1, 11, 12, ln707, Lq);               % second level: out 1, arms 11 and 12
    add(c, [11 21 0 0], ln50(L_link));           % links down to the first level
    add(c, [12 22 0 0], ln50(L_link));
    wilk(c, 21, 2, 3, ln707, Lq);                % first level: inputs 2, 3 and 4, 5
    wilk(c, 22, 4, 5, ln707, Lq);
    setports(c, [1 0], [2 0], [3 0], [4 0], [5 0]);
    sp = sparameters(c, f);

    [~, i0] = min(abs(f - f0));
    at0 = @(m, k) sp.Parameters(m, k, i0);
    thru = zeros(4, 1);  iso = [];
    for k = 2:5
        thru(k - 1) = -20*log10(abs(at0(1, k)));
        for m = k+1:5
            iso(end+1) = -20*log10(max(abs(squeeze(rfparam(sp, m, k)))));  %#ok<SAGROW>
        end
    end
    db_inb = @(x) max(20*log10(abs(x(inb))));
    rl_in  = max(arrayfun(@(k) db_inb(squeeze(rfparam(sp, k, k))), 2:5));
    rl_out = db_inb(squeeze(rfparam(sp, 1, 1)));
    ph = arrayfun(@(k) rad2deg(angle(at0(1, k))), 2:5);
    excess = mean(thru) - 10*log10(4);           % ideal 4 way split is 6.02 dB
    rows(end+1, :) = {er, mean(thru), excess, max(thru) - min(thru), max(ph) - min(ph), ...
                      min(iso), rl_in, rl_out, w50*1e3, w707*1e3, Lq*1e3}; %#ok<SAGROW>
    if er == 4.4, sp_nom = sp; end
end

T = cell2table(rows, 'VariableNames', {'epsilon_r', 'input_to_output_db', 'excess_loss_db', ...
    'loss_spread_db', 'phase_spread_deg', 'worst_isolation_db', 'worst_input_s11_db', ...
    'worst_output_s11_db', 'width_50_mm', 'width_70_mm', 'quarter_wave_mm'});
writetable(T, fullfile(repo, 'experiments', 'wilkinson-combiner.csv'));
disp(T);
fprintf('Combining loss on top of the ideal split at er 4.4: %.2f dB\n', T.excess_loss_db(T.epsilon_r == 4.4));

%% Plot
fig = figure('Color', 'w', 'Position', [100 100 1050 400]);
theme(fig, 'light');
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact');
ax = nexttile(tl); hold(ax, 'on');
for k = 2:5
    plot(ax, f/1e9, 20*log10(abs(squeeze(rfparam(sp_nom, 1, k)))), 'LineWidth', 1.4);
end
yline(ax, -10*log10(4), 'k--', 'ideal -6.02 dB');
xregion(ax, band(1)/1e9, band(2)/1e9);
grid(ax, 'on'); xlabel(ax, 'GHz'); ylabel(ax, 'input to output (dB)'); ylim(ax, [-8 -5.5]);
title(ax, 'Each input to the output');
ax = nexttile(tl); hold(ax, 'on');
plot(ax, f/1e9, 20*log10(abs(squeeze(rfparam(sp_nom, 1, 1)))), 'LineWidth', 1.4);
plot(ax, f/1e9, 20*log10(abs(squeeze(rfparam(sp_nom, 2, 2)))), 'LineWidth', 1.4);
plot(ax, f/1e9, 20*log10(abs(squeeze(rfparam(sp_nom, 3, 2)))), 'LineWidth', 1.4);
plot(ax, f/1e9, 20*log10(abs(squeeze(rfparam(sp_nom, 4, 2)))), 'LineWidth', 1.4);
xregion(ax, band(1)/1e9, band(2)/1e9);
grid(ax, 'on'); xlabel(ax, 'GHz'); ylabel(ax, 'dB');
legend(ax, 'output match', 'input match', 'isolation, same pair', 'isolation, other pair', 'Location', 'south');
title(ax, 'Match and isolation');
title(tl, 'Three 2 way Wilkinsons on 1.6 mm FR 4, circuit model');
exportgraphics(fig, fullfile(repo, 'results', 'wilkinson_combiner.png'), 'Resolution', 200);

%% ------------------------------------------------------------------------
function wilk(c, n_common, n_a, n_b, ln707, Lq)
% One 2 way Wilkinson: two quarter wave 70.7 ohm arms, 100 ohm across the ends
add(c, [n_common n_a 0 0], ln707(Lq));
add(c, [n_common n_b 0 0], ln707(Lq));
add(c, [n_a n_b], resistor(100));
end

function w = width_for(z0, er, h, t, f0)
w = fzero(@(w) getZ0(txlineMicrostrip('Width', w, 'Height', h, 'Thickness', t, 'EpsilonR', er), f0) - z0, ...
          [0.1*h 5*h]);
end

function L = quarter_wave(w, er, h, t, f0)
sp = sparameters(txlineMicrostrip('Width', w, 'Height', h, 'Thickness', t, 'EpsilonR', er, 'LineLength', 1e-3), f0);
L  = (pi/2) / (-angle(rfparam(sp, 2, 1)) / 1e-3);
end
