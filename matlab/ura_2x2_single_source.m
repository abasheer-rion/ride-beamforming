%% 2x2 URA at 5.8 GHz: find one source in azimuth AND elevation, then steer to it
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
% Ayan Basheer, Dhruv Patel, Mamadou Balde
%
% The 2x2 version of ula_5p8GHz_first_principles.m. Read that one first:
% the steering vector, the covariance matrix and the three estimators are
% identical, only the array shape changes. No toolboxes needed.
%
% Reproduces (experiments/ura-geometry.md):
%   - source at az 30, el 20 recovered exactly on a 0.5 deg grid
%   - azimuth beamwidth 60 deg for 2x2, 26.3 for 4x4, 26 for the 4-element line
%   - 2x2 has no sidelobes, the other two have a first sidelobe at -11.3 dB
%
% Angle convention: the array face is the y-z plane, broadside is +x.
%   azimuth   = left/right, measured from broadside toward +y
%   elevation = up/down, measured from the horizontal plane toward +z
% Both are 0 straight in front of the array.

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);

%% ------------------------------------------------------------------------
%  1. The array
%  ------------------------------------------------------------------------
prm = ride_params();
pos = ura_positions(2, 2, prm.d);   % 2 along y, 2 along z
N   = size(pos, 2);

fprintf('--- 2x2 array at %.1f GHz ---\n', prm.f/1e9);
fprintf('lambda = %.3f mm, spacing d = %.3f mm\n', prm.lambda*1e3, prm.d*1e3);
fprintf('element   y (mm)    z (mm)\n');
for k = 1:N
    fprintf('   %d     %+7.3f   %+7.3f\n', k, pos(2,k)*1e3, pos(3,k)*1e3);
end

%% ------------------------------------------------------------------------
%  2. Hand-check the steering vector
%  ------------------------------------------------------------------------
% Moving along y (element 1 -> 3) the phase should step by
%     180 * cos(el) * sin(az)  degrees     (d = lambda/2)
% and moving along z (element 1 -> 2) by
%     180 * sin(el)            degrees
% For az 30, el 20 that is 84.57 and 61.56 degrees.
az_true = 30;
el_true = 20;
a_true  = ura_steering(pos, prm.lambda, az_true, el_true);

fprintf('\n--- Hand-check at az %d, el %d ---\n', az_true, el_true);
fprintf('phase step along y: %6.2f deg  (expect %6.2f)\n', ...
        rad2deg(angle(a_true(3)/a_true(1))), 180*cosd(el_true)*sind(az_true));
fprintf('phase step along z: %6.2f deg  (expect %6.2f)\n', ...
        rad2deg(angle(a_true(2)/a_true(1))), 180*sind(el_true));

%% ------------------------------------------------------------------------
%  3. Simulate what the four antennas receive, build R
%  ------------------------------------------------------------------------
snr_db = 20;
rng(0);
X = simulate_array_data(a_true, prm.K, snr_db);
R = (X * X') / prm.K;

%% ------------------------------------------------------------------------
%  4. Direction finding: scan every (az, el), take the tallest peak
%  ------------------------------------------------------------------------
scan    = make_scan_grid(pos, prm.lambda, 0.5);
methods = {'beamscan', 'mvdr', 'music'};
P       = cell(1, 3);
est     = zeros(3, 4);   % az_coarse el_coarse az_fine el_fine

fprintf('\n--- Direction of arrival (true az %+.1f, el %+.1f) ---\n', az_true, el_true);
fprintf('             0.5 deg grid        zoomed in\n');
for m = 1:3
    P{m} = doa_spectrum(R, scan.A, methods{m}, 1);
    [azc, elc] = scan_peaks(scan, P{m}, 1);
    f = @(aa, ee) doa_spectrum(R, ura_steering(pos, prm.lambda, aa, ee), methods{m}, 1);
    [azf, elf] = refine_peak(f, azc, elc, scan.step);
    est(m, :) = [azc elc azf elf];
    fprintf('%-9s  az %+6.1f el %+6.1f   az %+7.3f el %+7.3f\n', ...
            methods{m}, azc, elc, azf, elf);
end

%% ------------------------------------------------------------------------
%  5. Beam steering: point the array at what we found
%  ------------------------------------------------------------------------
% Same rule as the line: weight each element by the phase the source put on
% it, so all four add up in phase in that direction.   w = a(az, el) / N
az_hat = est(3, 3);
el_hat = est(3, 4);
w = ura_steering(pos, prm.lambda, az_hat, el_hat) / N;

fprintf('\n--- Beamforming weights for az %+.2f, el %+.2f ---\n', az_hat, el_hat);
for k = 1:N
    fprintf('  element %d: magnitude %.3f, phase %+7.2f deg\n', ...
            k, abs(w(k)), rad2deg(angle(w(k))));
end

%% ------------------------------------------------------------------------
%  6. What the grid costs: beamwidth and sidelobes
%  ------------------------------------------------------------------------
% Azimuth cut through a broadside beam (el = 0) for three layouts.
cut     = -90:0.01:90;
layouts = {'2x2 URA ( 4 elements)', ura_positions(2, 2, prm.d);
           '4x4 URA (16 elements)', ura_positions(4, 4, prm.d);
           '4 element ULA        ', ura_positions(4, 1, prm.d)};
G = zeros(size(layouts, 1), numel(cut));

fprintf('\n--- Beamwidth and sidelobes (azimuth cut, broadside beam) ---\n');
for k = 1:size(layouts, 1)
    p  = layouts{k, 2};
    wk = ura_steering(p, prm.lambda, 0, 0) / size(p, 2);
    g  = abs(wk' * ura_steering(p, prm.lambda, cut, zeros(size(cut))));
    G(k, :) = 20*log10(g / max(g));
    [bw, sll] = pattern_stats(cut, G(k, :));
    if isnan(sll)
        fprintf('%s: 3 dB beamwidth %5.1f deg, no sidelobes\n', layouts{k,1}, bw);
    else
        fprintf('%s: 3 dB beamwidth %5.1f deg, first sidelobe %6.2f dB\n', layouts{k,1}, bw, sll);
    end
end

%% ------------------------------------------------------------------------
%  7. Plots
%  ------------------------------------------------------------------------
fig1 = figure('Name', '2x2 spatial spectra', 'Color', 'w', 'Position', [100 100 1100 420]);
theme(fig1, 'light');   % keep plots readable even if MATLAB is in dark mode
tl = tiledlayout(fig1, 1, 2, 'TileSpacing', 'compact');
titles = {'Beamscan: one wide blob', 'MUSIC: one sharp spike'};
which  = [1 3];   % beamscan and MUSIC
for k = 1:2
    ax = nexttile(tl);
    Pk = reshape(P{which(k)}, scan.size);
    imagesc(ax, scan.az, scan.el, 10*log10(Pk / max(Pk(:))));
    set(ax, 'YDir', 'normal'); axis(ax, 'equal', 'tight');
    clim(ax, [-30 0]); colorbar(ax);
    hold(ax, 'on');
    plot(ax, az_true, el_true, 'wo', 'MarkerSize', 12, 'LineWidth', 1.5);
    xlabel(ax, 'azimuth (deg)'); ylabel(ax, 'elevation (deg)');
    title(ax, titles{k});
end
title(tl, sprintf('2x2 URA, source at az %d el %d (white circle), SNR %d dB', ...
                  az_true, el_true, snr_db));

fig2 = figure('Name', 'Beamwidth: 2x2 vs 4x4 vs line', 'Color', 'w');
theme(fig2, 'light');   % keep plots readable even if MATLAB is in dark mode
plot(cut, G.', 'LineWidth', 1.4);
grid on; xlim([-90 90]); ylim([-40 2]);
yline(-3, 'k:', '-3 dB');
xlabel('azimuth (deg)'); ylabel('array response (dB)');
title('Azimuth cut of a broadside beam');
legend(strtrim(layouts(:, 1)), 'Location', 'south');

exportgraphics(fig1, fullfile(repo, 'results', 'ura2x2_spectra_az30_el20_snr20.png'), 'Resolution', 200);
exportgraphics(fig2, fullfile(repo, 'results', 'ura2x2_vs_4x4_vs_ula_beamwidth.png'), 'Resolution', 200);
fprintf('\nPlots saved to results/\n');

%% ------------------------------------------------------------------------
function [bw, sll] = pattern_stats(ang, g_dB)
% 3 dB beamwidth of the main lobe and level of the tallest sidelobe (NaN if
% there is none). The main lobe is the stretch around the peak that stays
% above -3 dB; a sidelobe is any other local maximum.
[~, ipk] = max(g_dB);
lo = find(g_dB(1:ipk) < -3, 1, 'last');
hi = ipk - 1 + find(g_dB(ipk:end) < -3, 1, 'first');
a_lo = interp1(g_dB(lo:lo+1), ang(lo:lo+1), -3);
a_hi = interp1(g_dB(hi-1:hi), ang(hi-1:hi), -3);
bw = a_hi - a_lo;

is_max = [false, g_dB(2:end-1) > g_dB(1:end-2) & g_dB(2:end-1) >= g_dB(3:end), false];
is_max(ipk) = false;
sll = max(g_dB(is_max));
if isempty(sll), sll = NaN; end
end
