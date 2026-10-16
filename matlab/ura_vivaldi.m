%% The 2x2 and 4x4 with Vivaldi elements instead of ideal ones
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
% Ayan Basheer, Dhruv Patel, Mamadou Balde
%
% Every other script uses ideal elements that hear every direction equally.
% Here each element is a Vivaldi, simulated with Antenna Toolbox's EM solver.
% The array maths does not change (total pattern = element pattern x array
% factor); what changes is how much signal arrives from each direction.
%
% THE VIVALDI IS A STAND-IN, NOT A DESIGN FOR FABRICATION. Antenna design is
% the antenna team's job. Antenna Toolbox's default design for 5.8 GHz is
% 64 mm wide, too wide for our 25.844 mm spacing, so this is a compact
% version (25 x 92 mm board) that fits, chosen from a small search for the
% best match at 5.8 GHz. It is a bare-metal model (no substrate) and an
% isolated element (no coupling to its neighbours). Swap in the antenna
% team's measured pattern when it exists.
%
% Mounting assumed: each board stands with its end-fire direction along +x
% (array broadside) and its plane horizontal, so the board plane is the
% azimuth cut and "across the board" is the elevation cut.
%
% Part 1, the element: match (S11) and directivity pattern.
% Part 2, array patterns (2x2 and 4x4) steered to 0 and 30 deg, with Vivaldis.
% Part 3, gain and coverage vs the TA targets (10 dB, max 3 dB drop), with
%   the same switch/combiner loss assumptions as ura_gain_and_coverage.m.
% Part 4, 2x2 MUSIC accuracy vs azimuth and vs elevation, ideal elements vs
%   Vivaldi. SNR is 20 dB at broadside in both; off-axis the Vivaldi's own
%   pattern lowers it.
%
% Output:  experiments/ura-vivaldi-element.csv
%          experiments/ura-vivaldi-gain.csv
%          experiments/ura-vivaldi-doa.csv
%          results/ura_vivaldi_element.png
%          results/ura_vivaldi_arrays.png
%          results/ura_vivaldi_doa.png
%
% Runtime: about 3 minutes.

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);

%% Settings
switch_loss_db = 0.6;                        % per SPDT, as in ura_gain_and_coverage.m
combiner_db    = [0.75 1.25];                % 2x2, 4x4 (estimates)
bits           = [2 3];                      % 2x2 uses 2-bit, 4x4 uses 3-bit
patch_shape    = @(off) cosd(off);           % field of the assumed patch model, for comparison
snr_db         = 20;                         % at broadside
n_trials       = 300;
sweep          = -60:15:60;                  % [deg]
rng(51);
prm = ride_params();
f   = prm.f;

%% Part 1: the Vivaldi element
TL  = 0.080;  GPL = TL + 0.012;
ant = vivaldi('TaperLength', TL, 'ApertureWidth', 0.024, 'OpeningRate', 80, ...
    'SlotLineWidth', 0.3e-3, 'CavityDiameter', 0.006, 'CavityToTaperSpacing', 0.003, ...
    'GroundPlaneLength', GPL, 'GroundPlaneWidth', 0.025, 'FeedOffset', GPL/2 - TL - 0.0015);
fprintf('--- Vivaldi stand-in: board %.0f x %.0f mm ---\n', GPL*1e3, 25);

fs  = 5.2e9:0.1e9:6.4e9;
s   = sparameters(ant, fs);
s11 = 20*log10(abs(squeeze(s.Parameters(1,1,:))));
[~, i58] = min(abs(fs - f));
s11_f = s11(i58);
fprintf('S11 at 5.8 GHz: %.1f dB  (mismatch loss %.2f dB)\n', s11_f, -10*log10(1 - 10^(s11_f/10)));

azg = -180:2:180;  elg = -90:2:90;
[Ddb, ~, ~] = pattern(ant, f, azg, elg);              % directivity, dBi, rows = el
D0  = Ddb(elg == 0, azg == 0);
efield = @(az, el) interp2(azg, elg, 10.^((Ddb - D0)/20), az, el, 'linear');   % 1 at broadside
fprintf('Directivity at broadside: %.2f dBi (peak %.2f dBi)\n', D0, max(Ddb(:)));

cut_az = Ddb(elg == 0, :) - D0;   cut_el = (Ddb(:, azg == 0) - D0).';
E = table(azg(:), cut_az(:), 'VariableNames', {'angle_deg', 'az_cut_db'});
E.el_cut_db = interp1(elg, cut_el, azg(:));          % el only spans +/-90 (NaN beyond)
writetable(E, fullfile(repo, 'experiments', 'ura-vivaldi-element.csv'));

%% Part 2: array patterns with Vivaldi elements (azimuth cut)
cut = -90:0.1:90;
ev  = efield(cut, zeros(size(cut)));
Garr = zeros(2, 2, numel(cut));                       % [array, steer, angle]
steers = [0 30];
for a = 1:2
    n = 2*a;  pos = ura_positions(n, n, prm.d);
    A = ura_steering(pos, prm.lambda, cut, zeros(size(cut)));
    for k = 1:2
        w = ura_steering(pos, prm.lambda, steers(k), 0) / (n*n);
        g = abs(w' * A) .* ev;
        Garr(a, k, :) = 20*log10(g / max(g));
    end
end

%% Part 3: gain and coverage, Vivaldi vs the patch model
rows = {};
fprintf('\n--- Gain and coverage (+/-60 deg) ---\n');
fprintf('array  bits  element   realised gain broadside   worst drop az / el   worst-point gain az / el\n');
for a = 1:2
    n = 2*a;  N = n*n;  pos = ura_positions(n, n, prm.d);
    step  = 360 / 2^bits(a);
    beams = asind((-180+step:step:180-step) / 180);
    losses = 2*bits(a)*switch_loss_db + combiner_db(a);
    for plane = 1:2                                      % 1 = azimuth cut, 2 = elevation cut
        if plane == 1, src = [sweep(1):0.25:sweep(end); zeros(1, 481)];
        else,          src = [zeros(1, 481); sweep(1):0.25:sweep(end)]; end
        Asrc = ura_steering(pos, prm.lambda, src(1,:), src(2,:));
        best = -inf(1, size(src, 2));
        for b = beams
            if plane == 1, wb = ura_steering(pos, prm.lambda, b, 0) / N;
            else,          wb = ura_steering(pos, prm.lambda, 0, b) / N; end
            best = max(best, 20*log10(abs(wb' * Asrc)));
        end
        off = acosd(cosd(src(1,:)) .* cosd(src(2,:)));   % angle off broadside
        drop_viv(plane)   = -min(best + 20*log10(efield(src(1,:), src(2,:)))); %#ok<SAGROW>
        drop_patch(plane) = -min(best + 20*log10(patch_shape(off)));          %#ok<SAGROW>
    end
    g_viv   = 10*log10(N) + D0 - (-10*log10(1 - 10^(s11_f/10))) - losses;
    g_patch = 10*log10(N) + 6  - losses;
    fprintf('  %dx%d   %d   Vivaldi        %5.1f dBi             %4.1f / %4.1f dB         %5.1f / %5.1f dBi\n', ...
            n, n, bits(a), g_viv, drop_viv, g_viv - drop_viv);
    fprintf('  %dx%d   %d   patch model    %5.1f dBi             %4.1f / %4.1f dB         %5.1f / %5.1f dBi\n', ...
            n, n, bits(a), g_patch, drop_patch, g_patch - drop_patch);
    rows(end+1, :) = {sprintf('%dx%d', n, n), bits(a), 'Vivaldi (EM stand-in)', g_viv, drop_viv(1), drop_viv(2)}; %#ok<SAGROW>
    rows(end+1, :) = {sprintf('%dx%d', n, n), bits(a), 'patch model (6 dBi, cos)', g_patch, drop_patch(1), drop_patch(2)}; %#ok<SAGROW>
end
TG = cell2table(rows, 'VariableNames', {'array', 'bits', 'element', 'realised_gain_broadside_dbi', ...
                                        'worst_drop_az_db', 'worst_drop_el_db'});
writetable(TG, fullfile(repo, 'experiments', 'ura-vivaldi-gain.csv'));

%% Part 4: 2x2 MUSIC accuracy vs angle, ideal vs Vivaldi
pos  = ura_positions(2, 2, prm.d);
scan = make_scan_grid(pos, prm.lambda, 0.5);
rows = {};
fprintf('\n--- 2x2 MUSIC, %d dB SNR at broadside, %d trials ---\n', snr_db, n_trials);
fprintf('  sweep        angle   ideal RMSE   Vivaldi RMSE (SNR there)   Vivaldi fails\n');
for plane = 1:2
    for v = sweep
        if plane == 1, az = v + 0.27; el = 0.13;  name = 'azimuth';
        else,          az = 0.27;     el = v + 0.13; name = 'elevation'; end
        snr_v = snr_db + 20*log10(efield(az, el));
        o_i = single_source_trials(pos, prm, scan, az, el, snr_db, n_trials);
        o_v = single_source_trials(pos, prm, scan, az, el, snr_v,  n_trials);
        fprintf('  %-9s   %+6.1f     %6.3f        %6.3f  (%5.1f dB)         %4.1f%%\n', ...
                name, v, o_i.rmse_angle_fine, o_v.rmse_angle_fine, snr_v, o_v.fails_pct);
        rows(end+1, :) = {name, v, az, el, o_i.rmse_angle_fine, o_v.rmse_angle_fine, snr_v, o_v.fails_pct}; %#ok<SAGROW>
    end
end
TD = cell2table(rows, 'VariableNames', {'sweep', 'angle_deg', 'az_deg', 'el_deg', ...
                'rmse_ideal_deg', 'rmse_vivaldi_deg', 'snr_vivaldi_db', 'fails_vivaldi_pct'});
writetable(TD, fullfile(repo, 'experiments', 'ura-vivaldi-doa.csv'));

%% Plots
fig1 = figure('Name', 'Vivaldi element', 'Color', 'w', 'Position', [100 100 1100 420]);
theme(fig1, 'light');   % keep plots readable even if MATLAB is in dark mode
tl = tiledlayout(fig1, 1, 2, 'TileSpacing', 'compact');
ax = nexttile(tl);
plot(ax, fs/1e9, s11, '-o', 'LineWidth', 1.4); hold(ax, 'on');
yline(ax, -10, 'k--', '-10 dB');  xline(ax, 5.8, 'k:', '5.8 GHz');
grid(ax, 'on'); xlabel(ax, 'frequency (GHz)'); ylabel(ax, 'S11 (dB)');
title(ax, 'Match of the Vivaldi stand-in');
ax = nexttile(tl);
ang = -90:2:90;
plot(ax, ang, interp1(azg, cut_az, ang), 'LineWidth', 1.4); hold(ax, 'on');
plot(ax, ang, interp1(elg, cut_el, ang), 'LineWidth', 1.4);
plot(ax, ang, 20*log10(patch_shape(ang)), 'k--', 'LineWidth', 1.1);
yline(ax, -3, 'k:', '-3 dB');
grid(ax, 'on'); xlim(ax, [-90 90]); ylim(ax, [-20 3]);
xlabel(ax, 'angle off broadside (deg)'); ylabel(ax, 'element pattern (dB, 0 = broadside)');
title(ax, sprintf('Element pattern (%.1f dBi at broadside)', D0));
legend(ax, 'Vivaldi, azimuth (board plane)', 'Vivaldi, elevation (across board)', 'patch model', 'Location', 'south');
title(tl, 'Compact 5.8 GHz Vivaldi stand-in (bare-metal EM model, 25 mm wide)');
exportgraphics(fig1, fullfile(repo, 'results', 'ura_vivaldi_element.png'), 'Resolution', 200);

fig2 = figure('Name', 'Arrays with Vivaldis', 'Color', 'w', 'Position', [100 100 1100 420]);
theme(fig2, 'light');
tl = tiledlayout(fig2, 1, 2, 'TileSpacing', 'compact');
names = {'2x2', '4x4'};
for a = 1:2
    ax = nexttile(tl);
    plot(ax, cut, squeeze(Garr(a, :, :)).', 'LineWidth', 1.4);
    grid(ax, 'on'); xlim(ax, [-90 90]); ylim(ax, [-40 2]);
    xlabel(ax, 'azimuth (deg)'); ylabel(ax, 'array response (dB)');
    title(ax, sprintf('%s with Vivaldi elements', names{a}));
    legend(ax, 'steered to 0', 'steered to 30', 'Location', 'south');
end
title(tl, 'Array patterns including the Vivaldi element pattern (azimuth cut)');
exportgraphics(fig2, fullfile(repo, 'results', 'ura_vivaldi_arrays.png'), 'Resolution', 200);

fig3 = figure('Name', 'DOA with Vivaldis', 'Color', 'w', 'Position', [100 100 1100 420]);
theme(fig3, 'light');
tl = tiledlayout(fig3, 1, 2, 'TileSpacing', 'compact');
planes = {'azimuth', 'elevation'};
for p = 1:2
    ax = nexttile(tl);
    k = strcmp(TD.sweep, planes{p});
    plot(ax, TD.angle_deg(k), TD.rmse_ideal_deg(k), '-o', 'LineWidth', 1.4); hold(ax, 'on');
    plot(ax, TD.angle_deg(k), TD.rmse_vivaldi_deg(k), '-s', 'LineWidth', 1.4);
    grid(ax, 'on'); xlabel(ax, sprintf('source %s (deg)', planes{p})); ylabel(ax, 'pointing error RMSE (deg)');
    title(ax, sprintf('2x2 MUSIC, %s sweep', planes{p}));
    legend(ax, 'ideal elements', 'Vivaldi elements', 'Location', 'north');
end
title(tl, sprintf('Same %d dB SNR at broadside; off-axis the Vivaldi hears less', snr_db));
exportgraphics(fig3, fullfile(repo, 'results', 'ura_vivaldi_doa.png'), 'Resolution', 200);
fprintf('\nSaved three CSVs in experiments/ and three plots in results/\n');
