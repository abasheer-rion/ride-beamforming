%% Gain and coverage: array gain, directivity, step loss and realised gain
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
% Ayan Basheer, Dhruv Patel, Mamadou Balde
%
% Our pattern plots are normalised (peak = 0 dB), so they never show how
% strong the beam is. This script puts numbers on that, against two targets
% from the TA:
%   1. the signal should not drop more than 3 dB anywhere we need coverage
%   2. about 10 dB of gain
%
% Part 1, gain vs array size and spacing (ideal isotropic elements):
%   array gain = 10*log10(N)   (SNR gain of N elements added in phase)
%   directivity, integrated numerically over the whole sphere, checked for
%   the 2x2 against the hand formula
%       D_2x2 = 4 / (1 + 2*sin(kd)/(kd) + sin(sqrt(2)*kd)/(sqrt(2)*kd))
%   with k = 2*pi/lambda (derivation in the comments of hand_d2x2 below).
% Part 2, worst drop across +/-60 deg azimuth when the beam can only point
%   in the steps a 2/3/4-bit phase shifter allows, without and with a
%   patch-like element roll-off (power ~ cos^2 of the angle off broadside,
%   i.e. -3 dB at 45 deg; an assumption until the antenna team measures).
% Part 3, realised gain estimate:
%   array gain + element gain - switch losses - combiner loss
%   at broadside, and at the worst point of the +/-60 deg coverage.
%
% The element gain and losses are ASSUMPTIONS in the Settings block. Swap in
% measured values when they exist.
%
% Output:  experiments/ura-gain-vs-spacing.csv
%          experiments/ura-gain-vs-bits.csv
%          results/ura_gain_vs_spacing.png
%          results/ura_gain_and_coverage.png

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);

%% Settings (assumptions: replace with measured values when available)
elem_gain_dbi  = 6.0;    % patch element gain, typical value, NOT measured
switch_loss_db = 0.6;    % per SPDT switch (SKY13585 datasheet: 0.65 dB)
combiner_db    = struct('n2', 0.75, 'n4', 1.25);   % 4-way / 16-way, estimate
target_dbi     = 10;     % TA target
max_drop_db    = 3;      % TA target
d_list         = 0.25:0.125:1.0;   % spacing in wavelengths
bits_list      = [2 3 4];
cover_az       = -60:0.25:60;      % coverage region, azimuth at el 0

prm = ride_params();
k   = 2*pi / prm.lambda;

%% Part 1: array gain and directivity vs spacing
[AZ, EL] = meshgrid(-180:0.5:180, -90:0.5:90);     % whole sphere
dOm      = cosd(EL(:)).' * (0.5*pi/180)^2;          % solid-angle weights
rows1 = {};
fprintf('--- Gain vs spacing (ideal isotropic elements, broadside beam) ---\n');
fprintf('array  d/lambda   array gain   directivity (numeric)   2x2 hand formula\n');
for n = [2 4]
    N = n*n;
    for dl = d_list
        pos = ura_positions(n, n, dl * prm.lambda);
        w   = ura_steering(pos, prm.lambda, 0, 0) / N;
        af2 = abs(w' * ura_steering(pos, prm.lambda, AZ(:), EL(:))).^2;
        D   = 4*pi * max(af2) / sum(af2 .* dOm);
        if n == 2
            Dh = hand_d2x2(k * dl * prm.lambda);
            hand_txt = sprintf('%6.2f dBi', 10*log10(Dh));
        else
            Dh = NaN;  hand_txt = '';
        end
        fprintf('  %dx%d    %5.3f     %6.2f dB          %6.2f dBi           %s\n', ...
                n, n, dl, 10*log10(N), 10*log10(D), hand_txt);
        rows1(end+1, :) = {sprintf('%dx%d', n, n), dl, 10*log10(N), 10*log10(D), 10*log10(Dh)}; %#ok<SAGROW>
    end
end
T1 = cell2table(rows1, 'VariableNames', {'array', 'd_over_lambda', 'array_gain_db', ...
                                         'directivity_dbi', 'directivity_hand_formula_dbi'});
writetable(T1, fullfile(repo, 'experiments', 'ura-gain-vs-spacing.csv'));

%% Part 2 and 3: worst drop over the coverage, and realised gain, vs bits
elem_field = cosd(cover_az);               % field ~ cos -> power ~ cos^2 (assumed patch)
rows2 = {};
fprintf('\n--- Coverage and realised gain vs phase-shifter bits (lambda/2, az cut, +/-60 deg) ---\n');
fprintf('array  bits  beams/axis  worst drop: array only / with patch   realised gain: broadside / worst point\n');
for n = [2 4]
    N    = n*n;
    pos  = ura_positions(n, n, prm.d);
    Asrc = ura_steering(pos, prm.lambda, cover_az, zeros(size(cover_az)));
    comb = combiner_db.(sprintf('n%d', n));
    for bits = bits_list
        step  = 360 / 2^bits;
        beams = asind((-180+step:step:180-step) / 180);    % 180 deg = endfire, unusable
        best  = -inf(size(cover_az));
        for b = beams
            wb   = ura_steering(pos, prm.lambda, b, 0) / N;
            best = max(best, 20*log10(abs(wb' * Asrc)));   % 0 dB = perfectly aimed
        end
        drop_arr   = -min(best);
        drop_patch = -min(best + 20*log10(elem_field));
        g_broad    = 10*log10(N) + elem_gain_dbi - 2*bits*switch_loss_db - comb;
        g_worst    = g_broad - drop_patch;
        fprintf('  %dx%d   %d      %2d          %5.2f dB / %5.2f dB                    %5.1f / %5.1f dBi\n', ...
                n, n, bits, numel(beams), drop_arr, drop_patch, g_broad, g_worst);
        rows2(end+1, :) = {sprintf('%dx%d', n, n), bits, numel(beams), drop_arr, drop_patch, ...
                           g_broad, g_worst}; %#ok<SAGROW>
    end
end
T2 = cell2table(rows2, 'VariableNames', {'array', 'bits', 'beams_per_axis', 'worst_drop_array_db', ...
    'worst_drop_with_patch_db', 'realised_gain_broadside_dbi', 'realised_gain_worst_dbi'});
writetable(T2, fullfile(repo, 'experiments', 'ura-gain-vs-bits.csv'));
fprintf('\nAssumed: element gain %.1f dBi, %.2f dB per switch (2 per bit), combiner %.2f / %.2f dB\n', ...
        elem_gain_dbi, switch_loss_db, combiner_db.n2, combiner_db.n4);

%% Plot 1: directivity vs spacing
is2 = strcmp(T1.array, '2x2');  is4 = strcmp(T1.array, '4x4');
fig1 = figure('Name', 'Gain vs spacing', 'Color', 'w');
theme(fig1, 'light');   % keep plots readable even if MATLAB is in dark mode
plot(T1.d_over_lambda(is2), T1.directivity_dbi(is2), 'o', 'MarkerSize', 8, 'LineWidth', 1.4); hold on;
dd = linspace(0.2, 1.05, 200);
plot(dd, 10*log10(hand_d2x2(2*pi*dd)), '-', 'LineWidth', 1.2, 'Color', [0 0.447 0.741]);
plot(T1.d_over_lambda(is4), T1.directivity_dbi(is4), 's-', 'MarkerSize', 8, 'LineWidth', 1.4);
yline(10*log10(4), ':', '2x2 array gain 6.0 dB', 'LabelHorizontalAlignment', 'left');
yline(10*log10(16), ':', '4x4 array gain 12.0 dB', 'LabelHorizontalAlignment', 'left');
xline(0.5, 'k:', '\lambda/2');
grid on; xlabel('spacing d / \lambda'); ylabel('directivity (dBi), ideal elements');
title('Directivity vs spacing: grows with size until grating lobes take a share');
legend('2x2 numeric', '2x2 hand formula', '4x4 numeric', 'Location', 'southeast');
exportgraphics(fig1, fullfile(repo, 'results', 'ura_gain_vs_spacing.png'), 'Resolution', 200);

%% Plot 2: worst drop and realised gain vs bits
fig2 = figure('Name', 'Coverage and realised gain', 'Color', 'w', 'Position', [100 100 1100 420]);
theme(fig2, 'light');
tl = tiledlayout(fig2, 1, 2, 'TileSpacing', 'compact');
r2 = strcmp(T2.array, '2x2');  r4 = strcmp(T2.array, '4x4');

ax = nexttile(tl);
bar(ax, bits_list, [T2.worst_drop_array_db(r2), T2.worst_drop_with_patch_db(r2), ...
                    T2.worst_drop_array_db(r4), T2.worst_drop_with_patch_db(r4)]);
yline(ax, max_drop_db, 'r--', 'TA limit 3 dB', 'LabelHorizontalAlignment', 'left');
grid(ax, 'on'); xlabel(ax, 'phase-shifter bits'); ylabel(ax, 'worst drop over \pm60\circ (dB)');
title(ax, 'Signal drop between beam steps');
legend(ax, '2x2 array only', '2x2 with patch', '4x4 array only', '4x4 with patch', 'Location', 'northeast');

ax = nexttile(tl);
plot(ax, bits_list, T2.realised_gain_broadside_dbi(r2), '-o', 'LineWidth', 1.4); hold(ax, 'on');
plot(ax, bits_list, T2.realised_gain_worst_dbi(r2), '--o', 'LineWidth', 1.4);
plot(ax, bits_list, T2.realised_gain_broadside_dbi(r4), '-s', 'LineWidth', 1.4);
plot(ax, bits_list, T2.realised_gain_worst_dbi(r4), '--s', 'LineWidth', 1.4);
yline(ax, target_dbi, 'r--', 'TA target 10 dB', 'LabelHorizontalAlignment', 'left');
grid(ax, 'on'); xticks(ax, bits_list); xlabel(ax, 'phase-shifter bits'); ylabel(ax, 'realised gain (dBi)');
title(ax, {'Estimated realised gain', sprintf('(assumes %.0f dBi patch, %.1f dB per switch)', elem_gain_dbi, switch_loss_db)});
legend(ax, '2x2 broadside', '2x2 worst point', '4x4 broadside', '4x4 worst point', ...
       'Location', 'southoutside', 'NumColumns', 2);
title(tl, 'TA targets: no more than 3 dB drop, about 10 dB gain');
exportgraphics(fig2, fullfile(repo, 'results', 'ura_gain_and_coverage.png'), 'Resolution', 200);
fprintf('Saved two CSVs in experiments/ and two plots in results/\n');

%% ------------------------------------------------------------------------
function D = hand_d2x2(kd)
% Directivity of a 2x2 of isotropic elements, spacing d, broadside beam.
% The 2x2 power pattern is the product of two 2-element patterns:
%     |AF|^2 = cos^2(kd*uy/2) * cos^2(kd*uz/2)   (peak 1)
% where uy, uz are direction components along the two grid axes. Using
% cos^2(x) = (1 + cos 2x)/2 it becomes
%     (1/4) * [1 + cos(kd*uy) + cos(kd*uz) + cos(kd*uy)*cos(kd*uz)]
% Integrated over the sphere, each cos term of one direction component t
% gives 2*pi * integral(-1..1) cos(a*t) dt = 4*pi * sin(a)/a; the product
% term splits into cos(kd(uy+uz)) and cos(kd(uy-uz)), whose components run
% along a diagonal with weight sqrt(2). So
%     integral = pi * [1 + 2*sin(kd)/kd + sin(sqrt2*kd)/(sqrt2*kd)]
% and D = 4*pi*peak / integral gives the line below.
D = 4 ./ (1 + 2*sin(kd)./kd + sin(sqrt(2)*kd)./(sqrt(2)*kd));
end
