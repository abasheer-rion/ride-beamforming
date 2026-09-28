%% 4x4 URA: amplitude tapering, sidelobes down, beam wider
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
% Ayan Basheer, Dhruv Patel, Mamadou Balde
%
% From Dhruv's Sept 22 notes: with uniform weights (every element 1/N) the
% first sidelobe is fixed (-11.3 dB for 4 elements per axis). Feeding the
% middle elements more and the edges less pushes the sidelobes down, at the
% cost of a wider main lobe and a little lost peak gain. This measures that
% trade on the 4x4 (the 2x2 has no sidelobes to reduce).
%
% The grid weight is the product of one window per axis, w_mn = w_m * w_n
% (as in the notes), built with kron(wy, wz) so it matches the element order
% of ura_positions.
%
% Part 1, beam patterns: for each window, the 3 dB beamwidth, the highest
%   sidelobe, and the taper loss (peak gain given up, in dB), for a
%   broadside beam and a beam steered to 30 deg.
% Part 2, what tapering buys when LISTENING: a strong source at az 0 and a
%   weak one 20 dB down at az 60, 65 and 70, under the uniform beam's
%   sidelobes. Uses the expected covariance at 20 dB SNR (what 200
%   snapshots approach), so the picture is not down to one noise draw.
%
% Textbook expectations: Chebyshev sets every sidelobe to exactly the level
% you ask for, Taylor gets close with less widening, Hamming is a strong
% taper on only 4 elements, and every taper widens the beam and costs gain.
%
% Needs Signal Processing Toolbox (hamming, chebwin, taylorwin).
%
% Output:  experiments/ura-4x4-tapering.csv
%          experiments/ura-4x4-tapering-weak-source.csv
%          results/ura4x4_tapering_patterns.png
%          results/ura4x4_tapering_weak_source.png

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);

%% ------------------------------------------------------------------------
%  1. The array and the windows
%  ------------------------------------------------------------------------
prm = ride_params();
pos = ura_positions(4, 4, prm.d);
N   = size(pos, 2);

names = {'uniform', 'Hamming', 'Taylor (nbar 2, -30 dB)', ...
         'Chebyshev -20 dB', 'Chebyshev -30 dB', 'Chebyshev -40 dB'};
win1d = {ones(4, 1), hamming(4), taylorwin(4, 2, -30), ...
         chebwin(4, 20), chebwin(4, 30), chebwin(4, 40)};

fprintf('--- 1D windows (weight on each of the 4 elements along an axis) ---\n');
for k = 1:numel(names)
    w1 = win1d{k} / max(win1d{k});
    fprintf('  %-24s %s\n', names{k}, mat2str(round(w1.', 3)));
end

%% ------------------------------------------------------------------------
%  2. Part 1: beam patterns, broadside and steered to 30 deg
%  ------------------------------------------------------------------------
cut    = -90:0.01:90;
steers = [0 30];
G      = zeros(numel(names), numel(cut), numel(steers));
rows   = {};

fprintf('\n--- Beam patterns (azimuth cut at el 0) ---\n');
fprintf('                          steer  3dB width   highest sidelobe   worst outside main lobe   taper loss\n');
for s = 1:numel(steers)
    for k = 1:numel(names)
        t = kron(win1d{k}, win1d{k});                         % w_mn = w_m * w_n
        w = t .* ura_steering(pos, prm.lambda, steers(s), 0) / sum(t);
        g = abs(w' * ura_steering(pos, prm.lambda, cut, zeros(size(cut))));
        G(k, :, s) = 20*log10(g / max(g));
        [bw, sll, sll_az, worst, worst_az] = pattern_stats(cut, G(k, :, s), steers(s));
        loss = 10*log10(abs(sum(t))^2 / (N * sum(abs(t).^2)));
        fprintf('  %-24s %4d   %5.1f deg   %7.2f dB at %+5.1f   %7.2f dB at %+5.1f       %5.2f dB\n', ...
                names{k}, steers(s), bw, sll, sll_az, worst, worst_az, loss);
        rows(end+1, :) = {names{k}, steers(s), bw, sll, sll_az, worst, worst_az, loss}; %#ok<SAGROW>
    end
    fprintf('\n');
end
fprintf(['(Hamming: NaN sidelobe = no sidelobe peak inside -90..+90 at all.\n' ...
         ' "worst outside main lobe" includes responses still rising at the +/-90 edges.)\n']);

T = cell2table(rows, 'VariableNames', {'window', 'steer_az_deg', 'beamwidth_3db_deg', ...
    'highest_sidelobe_db', 'highest_sidelobe_az_deg', 'worst_outside_main_lobe_db', ...
    'worst_outside_main_lobe_az_deg', 'taper_loss_db'});
writetable(T, fullfile(repo, 'experiments', 'ura-4x4-tapering.csv'));

%% ------------------------------------------------------------------------
%  3. Part 2: can a weak source be seen under a strong one's sidelobes?
%  ------------------------------------------------------------------------
% Strong source at az 0, weak source 20 dB down at az 60, 65 and 70, both at
% el 0, SNR 20 dB. R is the expected covariance (no random draw):
%     R = A * diag(powers) * A' + noise * I
% Beamscan is run with each window as its scanning weights; MUSIC for
% comparison. A peak counts as the weak source only if it stands at least
% 3 dB above the same spectrum with NO weak source (the control), so the
% strong source's own sidelobes are never mistaken for it.
%
% An earlier Monte Carlo version of this part scored "found" as a peak within
% 3 deg of the weak source. That turned out to be misleading: the tapered
% beamscan does show the weak source, but the strong source's sidelobe slope
% drags its peak 1-7 deg off, so it scored as a miss. And where a window's
% own sidelobe peak sat near the test angle, it scored false hits. Listing
% the peaks directly shows what is actually happening.
weak_az  = [60 65 70];
weak_db  = -20;
snr_db   = 20;
scan_az  = -90:0.05:90;
A_cut    = ura_steering(pos, prm.lambda, scan_az, zeros(size(scan_az)));
show2    = [1 3 5 6];                        % uniform, Taylor, Chebyshev -30, -40
rows2    = {};
spectra  = zeros(numel(show2) + 1, numel(scan_az));   % kept for the plot (az 65)

fprintf('--- Weak source %d dB down, strong source at az 0, SNR %d dB ---\n', weak_db, snr_db);
for a = 1:numel(weak_az)
    Asrc = ura_steering(pos, prm.lambda, [0; weak_az(a)], [0; 0]);
    R    = Asrc * diag([1, 10^(weak_db/10)]) * Asrc' + 10^(-snr_db/10) * eye(N);
    R0   = Asrc(:, 1) * Asrc(:, 1)' + 10^(-snr_db/10) * eye(N);   % control: no weak source
    fprintf('\nweak source at az %d:\n', weak_az(a));
    for j = 1:numel(show2) + 1
        if j <= numel(show2)
            t   = kron(win1d{show2(j)}, win1d{show2(j)});
            At  = t .* A_cut;
            P   = real(sum(conj(At) .* (R  * At), 1));
            P0  = real(sum(conj(At) .* (R0 * At), 1));
            lab = ['beamscan, ' names{show2(j)}];
        else
            P   = doa_spectrum(R,  A_cut, 'music', 2);
            P0  = doa_spectrum(R0, A_cut, 'music', 2);
            lab = 'MUSIC';
        end
        PdB  = 10*log10(P  / max(P));
        P0dB = 10*log10(P0 / max(P0));
        [pk_az, pk_db] = side_peaks(scan_az, PdB, 20);
        % A peak is the weak source only if it stands at least 3 dB above
        % what the same spectrum shows there with NO weak source. Otherwise
        % it is just the strong source's own sidelobe.
        rise = pk_db - interp1(scan_az, P0dB, pk_az);
        keep = rise >= 3;
        pk_az = pk_az(keep);  pk_db = pk_db(keep);
        [err, k] = min(abs(pk_az - weak_az(a)));
        if isempty(pk_az) || err > 20
            verdict = 'weak source NOT visible';
            az_seen = NaN;  lvl = NaN;
        else
            az_seen = pk_az(k);  lvl = pk_db(k);
            verdict = sprintf('weak source seen at az %.2f (%+.2f deg off), %.1f dB', ...
                              az_seen, az_seen - weak_az(a), lvl);
        end
        fprintf('  %-36s -> %s\n', lab, verdict);
        rows2(end+1, :) = {weak_az(a), lab, az_seen, az_seen - weak_az(a), lvl}; %#ok<SAGROW>
        if weak_az(a) == 65, spectra(j, :) = PdB; end
    end
end

W = cell2table(rows2, 'VariableNames', ...
    {'weak_az_deg', 'method', 'weak_seen_at_az_deg', 'bias_deg', 'weak_peak_db'});
writetable(W, fullfile(repo, 'experiments', 'ura-4x4-tapering-weak-source.csv'));

%% ------------------------------------------------------------------------
%  4. Plots
%  ------------------------------------------------------------------------
fig1 = figure('Name', '4x4 tapering: patterns', 'Color', 'w', 'Position', [100 100 1200 450]);
theme(fig1, 'light');   % keep plots readable even if MATLAB is in dark mode
tl = tiledlayout(fig1, 1, 2, 'TileSpacing', 'compact');
show = [1 2 3 5];       % uniform, Hamming, Taylor, Chebyshev -30 (keeps the plot readable)
for s = 1:numel(steers)
    ax = nexttile(tl);
    plot(ax, cut, squeeze(G(show, :, s)).', 'LineWidth', 1.4);
    grid(ax, 'on'); xlim(ax, [-90 90]); ylim(ax, [-50 2]);
    yline(ax, -3, 'k:', '-3 dB');
    xlabel(ax, 'azimuth (deg)'); ylabel(ax, 'array response (dB)');
    title(ax, sprintf('Beam steered to az %d', steers(s)));
    legend(ax, names(show), 'Location', 'south');
end
title(tl, '4x4 URA: amplitude tapering trades a wider beam for lower sidelobes');
exportgraphics(fig1, fullfile(repo, 'results', 'ura4x4_tapering_patterns.png'), 'Resolution', 200);

fig2 = figure('Name', '4x4 tapering: weak source', 'Color', 'w', 'Position', [100 100 1000 450]);
theme(fig2, 'light');
plot(scan_az, spectra.', 'LineWidth', 1.3); hold on;
xline(65, 'k--', 'weak source (-20 dB)', 'LabelOrientation', 'horizontal', ...
      'LabelVerticalAlignment', 'bottom');
grid on; xlim([-90 90]); ylim([-50 2]);
xlabel('azimuth (deg)'); ylabel('spectrum (dB, normalised)');
title('Strong source at az 0, weak source 20 dB down at az 65, SNR 20 dB');
legend([strcat({'beamscan, '}, names(show2)), {'MUSIC'}], 'Location', 'southwest');
exportgraphics(fig2, fullfile(repo, 'results', 'ura4x4_tapering_weak_source.png'), 'Resolution', 200);
fprintf('\nSaved two CSVs in experiments/ and two plots in results/\n');

%% ------------------------------------------------------------------------
function [az, lvl] = side_peaks(ang, P_dB, guard_deg)
% Local peaks more than guard_deg away from az 0 (the strong source's main
% lobe), as column vectors of azimuth and level.
is_max = [false, P_dB(2:end-1) > P_dB(1:end-2) & P_dB(2:end-1) >= P_dB(3:end), false];
is_max(abs(ang) <= guard_deg) = false;
az  = ang(is_max);
lvl = P_dB(is_max);
end

function [bw, sll, sll_az, worst, worst_az] = pattern_stats(ang, g_dB, steer)
% 3 dB beamwidth of the main lobe (the lobe at the steering angle); the
% level and azimuth of the highest other local maximum (a true sidelobe, NaN
% if none); and the WORST response anywhere outside the main lobe, which also
% catches a response still rising at the +/-90 deg edges. Those edge rises are
% the skirt of a grating lobe just outside the visible region, and they are
% not local maxima, so the sidelobe figure alone misses them.
[~, ipk] = min(abs(ang - steer));
lo = find(g_dB(1:ipk) < -3, 1, 'last');
hi = ipk - 1 + find(g_dB(ipk:end) < -3, 1, 'first');
a_lo = interp1(g_dB(lo:lo+1), ang(lo:lo+1), -3);
a_hi = interp1(g_dB(hi-1:hi), ang(hi-1:hi), -3);
bw = a_hi - a_lo;

% Main lobe = from the peak down to the first null (local minimum) each side.
n_lo = ipk;  while n_lo > 1          && g_dB(n_lo-1) <= g_dB(n_lo), n_lo = n_lo - 1; end
n_hi = ipk;  while n_hi < numel(g_dB) && g_dB(n_hi+1) <= g_dB(n_hi), n_hi = n_hi + 1; end
outside = [1:n_lo-1, n_hi+1:numel(g_dB)];
if isempty(outside)
    worst = NaN;  worst_az = NaN;
else
    [worst, k] = max(g_dB(outside));
    worst_az = ang(outside(k));
end

is_max = [false, g_dB(2:end-1) > g_dB(1:end-2) & g_dB(2:end-1) >= g_dB(3:end), false];
is_max(n_lo:n_hi) = false;                           % ignore the main lobe itself
if ~any(is_max)
    sll = NaN;  sll_az = NaN;
    return;
end
idx = find(is_max);
[sll, k] = max(g_dB(idx));
sll_az = ang(idx(k));
end
