%% 2x2 URA at 5.8 GHz with FULL-wavelength spacing: grating lobes
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
% Ayan Basheer, Dhruv Patel, Mamadou Balde
%
% Copy of ura_2x2_single_source.m with the element spacing changed from
% lambda/2 (25.844 mm) to lambda (51.688 mm), to show why we use lambda/2.
%
% What it should show:
%   - a beam steered to 30 deg gets a full-height copy (grating lobe) at -30 deg
%   - MUSIC finds several equally tall peaks for one source, so the
%     estimated direction can be wrong
%
% Why it happens: a phase can only be measured between -180 and +180 deg.
% With d = lambda/2 the phase step between neighbours never leaves that
% range, so every direction gives a different set of phases. With d = lambda
% the step can go past 180 and wrap around, and then two different
% directions produce exactly the same phases. The array cannot tell them
% apart, in the beam pattern (grating lobes) or in direction finding (alias
% peaks).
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
d   = prm.lambda;               % FULL wavelength spacing (was prm.d = lambda/2)
pos = ura_positions(2, 2, d);   % 2 along y, 2 along z
N   = size(pos, 2);

fprintf('--- 2x2 array at %.1f GHz ---\n', prm.f/1e9);
fprintf('lambda = %.3f mm, spacing d = %.3f mm  (d/lambda = %.2f)\n', ...
        prm.lambda*1e3, d*1e3, d/prm.lambda);
fprintf('element   y (mm)    z (mm)\n');
for k = 1:N
    fprintf('   %d     %+7.3f   %+7.3f\n', k, pos(2,k)*1e3, pos(3,k)*1e3);
end

%% ------------------------------------------------------------------------
%  2. Hand-check the steering vector, and watch the phase wrap
%  ------------------------------------------------------------------------
% Moving along y (element 1 -> 3) the phase should step by
%     360 * (d/lambda) * cos(el) * sin(az)  degrees
% and moving along z (element 1 -> 2) by
%     360 * (d/lambda) * sin(el)            degrees
% With d = lambda and a source at az 30, el 20 that is 169.14 and 123.13
% degrees. Both are inside +/-180, so they are measured correctly.
az_true = 30;
el_true = 20;
a_true  = ura_steering(pos, prm.lambda, az_true, el_true);

fprintf('\n--- Hand-check at az %d, el %d ---\n', az_true, el_true);
fprintf('phase step along y: %7.2f deg  (expect %7.2f)\n', ...
        rad2deg(angle(a_true(3)/a_true(1))), 360*(d/prm.lambda)*cosd(el_true)*sind(az_true));
fprintf('phase step along z: %7.2f deg  (expect %7.2f)\n', ...
        rad2deg(angle(a_true(2)/a_true(1))), 360*(d/prm.lambda)*sind(el_true));

% Now a source at az 60, el 0. The formula says 311.8 deg along y, which is
% past 180, so the measurement wraps to 311.8 - 360 = -48.2 deg. A source at
% az -7.7 deg produces exactly that -48.2 deg too. Same phases, two
% directions: that is the ambiguity behind every grating lobe.
a_wrap  = ura_steering(pos, prm.lambda, 60, 0);
step    = rad2deg(angle(a_wrap(3)/a_wrap(1)));
az_twin = asind(step / (360*d/prm.lambda));
a_twin  = ura_steering(pos, prm.lambda, az_twin, 0);
fprintf('\n--- The wrap, at az 60, el 0 ---\n');
fprintf('phase step along y: %7.2f deg  (formula says %7.2f, wrapped into +/-180)\n', ...
        step, 360*(d/prm.lambda)*sind(60));
% Compare phases RELATIVE to element 1. The two vectors can differ by one
% overall phase (here exactly 180 deg, because the elements sit at +/-d/2),
% and an overall phase changes nothing: not the pattern, not R, not MUSIC.
same = @(a, b) max(abs(a/a(1) - b/b(1)));
fprintf('a source at az %+.1f gives the same step, and the same steering vector:\n', az_twin);
fprintf('  largest difference in relative phase between the two = %.1e\n', same(a_wrap, a_twin));

%% ------------------------------------------------------------------------
%  3. Simulate what the four antennas receive, build R
%  ------------------------------------------------------------------------
snr_db = 20;
rng(0);
X = simulate_array_data(a_true, prm.K, snr_db);
R = (X * X') / prm.K;

%% ------------------------------------------------------------------------
%  4. Direction finding: now there is more than one "right" answer
%  ------------------------------------------------------------------------
% Where should the copies be? Along each axis the array only knows the
% phase modulo 360 deg, so the direction components
%     u_y = cos(el)*sin(az)   and   u_z = sin(el)
% are only known modulo lambda/d = 1. Every (u_y + m, u_z + n) that is still
% a real direction (u_y^2 + u_z^2 <= 1) looks identical to the true source.
alias = alias_directions(az_true, el_true, d/prm.lambda);
fprintf('\n--- Directions that look identical to the source ---\n');
for k = 1:size(alias, 1)
    fprintf('  az %+7.2f  el %+7.2f\n', alias(k, 1), alias(k, 2));
end

scan    = make_scan_grid(pos, prm.lambda, 0.5);
methods = {'beamscan', 'mvdr', 'music'};
P       = cell(1, 3);

fprintf('\n--- Direction of arrival (true az %+.1f, el %+.1f) ---\n', az_true, el_true);
fprintf('Tallest peak each method reports:\n');
for m = 1:3
    P{m} = doa_spectrum(R, scan.A, methods{m}, 1);
    [azc, elc] = scan_peaks(scan, P{m}, 1);
    f = @(aa, ee) doa_spectrum(R, ura_steering(pos, prm.lambda, aa, ee), methods{m}, 1);
    [azf, elf] = refine_peak(f, azc, elc, scan.step);
    fprintf('  %-9s  az %+7.2f  el %+7.2f   (%.1f deg from the true source)\n', ...
            methods{m}, azf, elf, angular_error(azf, elf, az_true, el_true));
end

% MUSIC's four tallest peaks, each zoomed in, with their heights compared.
% If the copies are real they should all be (almost) exactly as tall.
f_music = @(aa, ee) doa_spectrum(R, ura_steering(pos, prm.lambda, aa, ee), 'music', 1);
[az4, el4] = scan_peaks(scan, P{3}, 4);
h4 = zeros(size(az4));
for k = 1:numel(az4)
    [az4(k), el4(k)] = refine_peak(f_music, az4(k), el4(k), scan.step);
    h4(k) = f_music(az4(k), el4(k));
end
fprintf('\nMUSIC, four tallest peaks (which one counts as "tallest" is down to noise):\n');
for k = 1:numel(az4)
    fprintf('  az %+7.2f  el %+7.2f   height %+6.2f dB relative to the tallest\n', ...
            az4(k), el4(k), 10*log10(h4(k) / max(h4)));
end

%% ------------------------------------------------------------------------
%  5. Beam steering: the weights cannot pick one direction either
%  ------------------------------------------------------------------------
% w = a(az, el) / N as before. But the copies have the same steering vector
% as the true source, so they also get the same weights. Steering "to the
% source" steers to every copy at once.
w_true  = ura_steering(pos, prm.lambda, az_true, el_true) / N;
w_alias = ura_steering(pos, prm.lambda, alias(2, 1), alias(2, 2)) / N;

fprintf('\n--- Beamforming weights for az %+.1f, el %+.1f ---\n', az_true, el_true);
for k = 1:N
    fprintf('  element %d: magnitude %.3f, phase %+7.2f deg\n', ...
            k, abs(w_true(k)), rad2deg(angle(w_true(k))));
end
fprintf('weights for the copy at az %+.2f, el %+.2f differ by at most %.1e (relative phase)\n', ...
        alias(2, 1), alias(2, 2), same(w_true, w_alias));

%% ------------------------------------------------------------------------
%  6. Beam pattern: steer to 30 deg and look for full-height copies
%  ------------------------------------------------------------------------
% Azimuth cut (el = 0) of a beam steered to az 30, for four spacings.
% A grating lobe sits where  sin(az) = sin(30) +/- m * lambda/d  (m = 1, 2...)
% and it only shows up if that is between -1 and +1. So it enters the
% visible region once  d > lambda / (1 + sin 30) = 0.667 lambda.
steer_az   = 30;
cut        = -90:0.01:90;
d_list     = [0.5 0.6 0.75 1.0];        % in wavelengths
G          = zeros(numel(d_list), numel(cut));

fprintf('\n--- Beam steered to az %d: grating lobes vs spacing ---\n', steer_az);
fprintf('  (a grating lobe enters once d > %.3f lambda)\n', 1/(1 + sind(steer_az)));
for k = 1:numel(d_list)
    p  = ura_positions(2, 2, d_list(k) * prm.lambda);
    wk = ura_steering(p, prm.lambda, steer_az, 0) / size(p, 2);
    g  = abs(wk' * ura_steering(p, prm.lambda, cut, zeros(size(cut))));
    G(k, :) = 20*log10(g / max(g));

    s_gl  = sind(steer_az) + (-3:3) / d_list(k);         % candidate lobes
    s_gl  = s_gl(abs(s_gl) <= 1 & abs(s_gl - sind(steer_az)) > 1e-9);
    if isempty(s_gl)
        fprintf('  d = %.2f lambda (%5.2f mm): no grating lobe\n', ...
                d_list(k), d_list(k)*prm.lambda*1e3);
    else
        az_gl = asind(s_gl);
        lvl   = interp1(cut, G(k, :), az_gl);
        fprintf('  d = %.2f lambda (%5.2f mm): grating lobe at az %s, level %s dB\n', ...
                d_list(k), d_list(k)*prm.lambda*1e3, mat2str(round(az_gl, 1)), mat2str(round(lvl, 2)));
    end
end

%% ------------------------------------------------------------------------
%  7. Plots
%  ------------------------------------------------------------------------
% Plot 1: MUSIC map for the same source, lambda/2 next to lambda.
pos_half  = ura_positions(2, 2, prm.lambda/2);
scan_half = make_scan_grid(pos_half, prm.lambda, 0.5);
rng(0);
X_half = simulate_array_data(ura_steering(pos_half, prm.lambda, az_true, el_true), prm.K, snr_db);
P_half = doa_spectrum((X_half * X_half') / prm.K, scan_half.A, 'music', 1);

fig1 = figure('Name', 'MUSIC map: lambda/2 vs lambda', 'Color', 'w', 'Position', [100 100 1100 420]);
theme(fig1, 'light');   % keep plots readable even if MATLAB is in dark mode
tl = tiledlayout(fig1, 1, 2, 'TileSpacing', 'compact');
maps   = {reshape(P_half, scan_half.size), reshape(P{3}, scan.size)};
titles = {'d = \lambda/2 (25.8 mm): one peak', 'd = \lambda (51.7 mm): four identical peaks'};
for k = 1:2
    ax = nexttile(tl);
    imagesc(ax, scan.az, scan.el, 10*log10(maps{k} / max(maps{k}(:))));
    set(ax, 'YDir', 'normal'); axis(ax, 'equal', 'tight');
    clim(ax, [-30 0]); colorbar(ax);
    hold(ax, 'on');
    if k == 2
        plot(ax, alias(2:end, 1), alias(2:end, 2), 'wx', 'MarkerSize', 14, 'LineWidth', 2);
    end
    plot(ax, az_true, el_true, 'wo', 'MarkerSize', 12, 'LineWidth', 1.5);
    xlabel(ax, 'azimuth (deg)'); ylabel(ax, 'elevation (deg)');
    title(ax, titles{k});
end
title(tl, sprintf(['MUSIC, one source at az %d el %d (circle), SNR %d dB. ' ...
                   'Crosses = predicted copies'], az_true, el_true, snr_db));

% Plot 2: beam pattern steered to 30 deg, for each spacing.
fig2 = figure('Name', 'Grating lobes vs spacing', 'Color', 'w');
theme(fig2, 'light');
plot(cut, G.', 'LineWidth', 1.4);
grid on; xlim([-90 90]); ylim([-40 2]);
xline(steer_az, 'k--', 'steered here', 'LabelOrientation', 'horizontal');
xlabel('azimuth (deg)'); ylabel('array response (dB)');
title(sprintf('2x2 beam steered to az %d: full-height copies appear as d grows', steer_az));
legend(compose('d = %.2f \\lambda', d_list), 'Location', 'south');

exportgraphics(fig1, fullfile(repo, 'results', 'ura2x2_grating_lobes_music_maps.png'), 'Resolution', 200);
exportgraphics(fig2, fullfile(repo, 'results', 'ura2x2_grating_lobes_pattern_cut.png'), 'Resolution', 200);
fprintf('\nPlots saved to results/\n');

%% ------------------------------------------------------------------------
function alias = alias_directions(az, el, d_over_lambda)
% Every direction whose phases match (az, el) modulo 360 deg on a grid with
% spacing d. First row is the true direction itself.
uy = cosd(el) * sind(az);
uz = sind(el);
alias = [az el];
for my = -3:3
    for mz = -3:3
        if my == 0 && mz == 0, continue; end
        uy2 = uy + my / d_over_lambda;
        uz2 = uz + mz / d_over_lambda;
        if uy2^2 + uz2^2 < 1
            el2 = asind(uz2);
            alias(end+1, :) = [asind(uy2 / cosd(el2)), el2]; %#ok<AGROW>
        end
    end
end
end
