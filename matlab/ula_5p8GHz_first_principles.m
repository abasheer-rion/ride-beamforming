%% 5.8 GHz four-element ULA: direction finding and beam steering, from scratch
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
% Ayan Basheer, Dhruv Patel, Mamadou Balde
%
% This script uses NO toolboxes. Every equation is written out so you can see
% where each number comes from. Run the toolbox version afterwards and check
% that the two agree - if they do, you understand the math AND the toolbox.
%
% Angle convention used everywhere in this file:
%   theta is measured from BROADSIDE (the normal to the array face).
%   theta = 0   -> source straight in front of the array
%   theta > 0   -> source off to one side
% This is the same convention as the Dphi = (2*pi*d/lambda)*sin(theta) formula
% in our notes, and the same as the azimuth angle a ULA uses in the Phased
% Array System Toolbox.

clear; close all; clc;

%% ------------------------------------------------------------------------
%  1. Frequency, wavelength, spacing
%  ------------------------------------------------------------------------
c      = 299792458;      % [m/s] speed of light (exact). Using 3e8 changes
                         %       lambda by 0.07%, which is invisible here.
f      = 5.8e9;          % [Hz]  carrier - THIS is our operating frequency now.
                         %       The old 2.4/2.45 GHz numbers are dead.
lambda = c/f;            % [m]   wavelength
d      = lambda/2;       % [m]   element spacing (half-wavelength baseline)
N      = 4;              % number of antenna elements

fprintf('--- Array parameters ---\n');
fprintf('f       = %.2f GHz\n', f/1e9);
fprintf('lambda  = %.2f mm\n',  lambda*1e3);
fprintf('d       = %.2f mm  (lambda/2)\n\n', d*1e3);

% Why lambda/2? Two competing pressures:
%   - Bigger d  -> wider aperture -> sharper beam, better angle resolution.
%   - Bigger d  -> the phase difference between elements wraps past 180 deg
%                  for angles inside the field of view, and the array can no
%                  longer tell one direction from another. That ambiguity
%                  shows up as extra "grating lobes" in the pattern.
% d = lambda/2 is the largest spacing that stays unambiguous over the full
% -90..+90 deg field of view. See the experiment at the bottom of this file.

%% ------------------------------------------------------------------------
%  2. Element positions
%  ------------------------------------------------------------------------
% Put the elements in a line and measure position from the CENTRE of the
% array. Centring is not required, but it makes the steering vector
% symmetric and the phases easier to read.
n = (0:N-1).';                 % element index 0,1,2,3 (column)
p = (n - (N-1)/2) * d;         % [m] positions: -1.5d, -0.5d, +0.5d, +1.5d

%% ------------------------------------------------------------------------
%  3. THE STEERING VECTOR - this is the whole project in one equation
%  ------------------------------------------------------------------------
% A plane wave from angle theta hits the elements at different times because
% they sit at different positions along the line.
%
%   extra path length to element n:   dL_n = p_n * sin(theta)
%   extra phase at element n:         dphi_n = (2*pi/lambda) * p_n * sin(theta)
%
% So the signal measured at element n is the source signal times exp(1j*dphi_n).
% Collect those N complex numbers into a column vector and you have a(theta),
% the "steering vector" - the array's fingerprint for a source at theta.
%
%   a(theta) = exp( 1j * (2*pi/lambda) * p * sin(theta) )
%
% (The sign in the exponent is a convention. Pick one and never change it.
%  Everything downstream - DOA and beamforming - must use the same one.)

steer = @(th_deg) exp(1j * (2*pi/lambda) * (p * sind(th_deg(:).')));

% Sanity check against the hand calculation in our notes:
% with d = lambda/2 and theta = 30 deg,
%   Dphi = (2*pi*d/lambda)*sin(30) = pi*0.5 = pi/2 = 90 deg between neighbours.
a_check = steer(30);
fprintf('--- Hand-check at theta = 30 deg ---\n');
fprintf('phase at each element (deg): %s\n', ...
        mat2str(round(rad2deg(angle(a_check(:).')), 2)));
fprintf('adjacent element difference: %.2f deg   (expect 90)\n\n', ...
        rad2deg(angle(a_check(2)/a_check(1))));

%% ------------------------------------------------------------------------
%  4. Simulate what the four antennas actually receive
%  ------------------------------------------------------------------------
theta_true = 30;        % [deg] where the 5.8 GHz source really is
K          = 200;       % number of snapshots (time samples)
SNR_dB     = 20;        % signal-to-noise ratio per element

rng(0);                 % fixed seed so the numbers repeat run to run

% Narrowband source: a unit-power complex baseband signal. We do not model
% the 5.8 GHz carrier explicitly - narrowband array processing only cares
% about the PHASE the carrier picks up crossing the array, and that is what
% the steering vector already encodes.
s = (randn(1,K) + 1j*randn(1,K)) / sqrt(2);

a_true = steer(theta_true);                 % N x 1
noise_power = 10^(-SNR_dB/10);
nse = sqrt(noise_power/2) * (randn(N,K) + 1j*randn(N,K));

X = a_true * s + nse;                       % N x K  <- the received data

%% ------------------------------------------------------------------------
%  5. Sample covariance matrix
%  ------------------------------------------------------------------------
% Every DOA algorithm below reads this one N x N matrix, not the raw data.
% R holds the average correlation between every pair of elements, which is
% exactly where the direction information lives.
R = (X * X') / K;

%% ------------------------------------------------------------------------
%  6. DOA algorithm 1: conventional beamscan (Bartlett)
%  ------------------------------------------------------------------------
% Idea: point the array at every candidate angle in turn and ask "how much
% power do I get?" The angle that returns the most power is the answer.
%
%   P_bartlett(theta) = a(theta)' * R * a(theta) / (a' * a)
%
% Simple, always stable, but the peak is as wide as the array's natural beam,
% so two nearby sources merge into one bump.

scan = -90:0.1:90;              % candidate angles [deg]
A    = steer(scan);             % N x M, one steering vector per candidate

P_bartlett = real(sum(conj(A) .* (R*A), 1)) ./ sum(conj(A).*A, 1);

%% ------------------------------------------------------------------------
%  7. DOA algorithm 2: MVDR / Capon
%  ------------------------------------------------------------------------
% Idea: instead of just pointing at theta, find the weights that keep theta
% at unit gain while actively MINIMISING everything else. Interference gets
% nulled, so peaks are much sharper than Bartlett.
%
%   P_mvdr(theta) = 1 / ( a(theta)' * inv(R) * a(theta) )
%
% "Diagonal loading" (the tiny term added to R) keeps the inverse stable when
% there are few snapshots or the sources are correlated.

R_loaded = R + 1e-6*trace(R)/N * eye(N);
Rinv     = inv(R_loaded);
P_mvdr   = 1 ./ real(sum(conj(A) .* (Rinv*A), 1));

%% ------------------------------------------------------------------------
%  8. DOA algorithm 3: MUSIC
%  ------------------------------------------------------------------------
% Idea: split the measurement space in two. With L sources and N elements,
% the L largest eigenvalues of R belong to the signals; the remaining N-L
% eigenvectors span the NOISE subspace, which is perpendicular to every true
% steering vector.
%
% So scan theta and measure how perpendicular a(theta) is to the noise
% subspace. At the true angle that projection collapses to (almost) zero and
% the reciprocal blows up into a very sharp spike.
%
%   P_music(theta) = 1 / || En' * a(theta) ||^2
%
% MUSIC resolves sources far closer together than Bartlett can - but you have
% to tell it how many sources there are, and it degrades if they are coherent
% (which is exactly what multipath produces - worth testing later).

L = 1;                               % number of sources we assume are present
[V, D]    = eig(R);
[~, idx]  = sort(real(diag(D)), 'descend');
V         = V(:, idx);
En        = V(:, L+1:end);           % noise subspace: N x (N-L)

P_music = 1 ./ real(sum(abs(En' * A).^2, 1));

%% ------------------------------------------------------------------------
%  9. Read the estimates off the peaks
%  ------------------------------------------------------------------------
[~, i1] = max(P_bartlett); theta_bartlett = scan(i1);
[~, i2] = max(P_mvdr);     theta_mvdr     = scan(i2);
[~, i3] = max(P_music);    theta_music    = scan(i3);

fprintf('--- Direction of arrival ---\n');
fprintf('true angle      : %+7.2f deg\n', theta_true);
fprintf('beamscan        : %+7.2f deg   (error %+.2f)\n', theta_bartlett, theta_bartlett-theta_true);
fprintf('MVDR  / Capon   : %+7.2f deg   (error %+.2f)\n', theta_mvdr,     theta_mvdr    -theta_true);
fprintf('MUSIC           : %+7.2f deg   (error %+.2f)\n\n', theta_music,  theta_music   -theta_true);

%% ------------------------------------------------------------------------
%  10. Beamforming: point the array at what we just found
%  ------------------------------------------------------------------------
% Direction finding was "which a(theta) best explains the data".
% Beamforming is the same equation run backwards: to look at theta_hat, weight
% each element by the CONJUGATE of the phase that direction would produce, so
% that all four elements line up in phase and add coherently.
%
%   w = a(theta_hat) / N          (conventional / delay-and-sum)
%
% The array response to a source at theta is then  w' * a(theta), which peaks
% at theta = theta_hat by construction.

theta_hat = theta_music;             % use the sharpest estimator

w_steered   = steer(theta_hat) / N;  % beam pointed at the source
w_unsteered = ones(N,1) / N;         % all elements equal -> beam at broadside

fprintf('--- Beamforming weights for %.2f deg ---\n', theta_hat);
for k = 1:N
    fprintf('  element %d:  magnitude %.3f, phase %+7.2f deg\n', ...
            k, abs(w_steered(k)), rad2deg(angle(w_steered(k))));
end
fprintf('  (phase step between neighbours: %+.2f deg)\n\n', ...
        rad2deg(angle(w_steered(2)/w_steered(1))));

% Array patterns: response of each weight set across all angles
G_unsteered = w_unsteered' * A;
G_steered   = w_steered'   * A;

dB = @(g) 20*log10(abs(g)/max(abs(g)));

%% ------------------------------------------------------------------------
%  11. Plots
%  ------------------------------------------------------------------------
figure('Name','Spatial spectrum - where is the source?','Color','w');
plot(scan, 10*log10(P_bartlett/max(P_bartlett)), 'LineWidth', 1.4); hold on;
plot(scan, 10*log10(P_mvdr    /max(P_mvdr)),     'LineWidth', 1.4);
plot(scan, 10*log10(P_music   /max(P_music)),    'LineWidth', 1.4);
xline(theta_true, 'k--', 'true angle', 'LabelOrientation','horizontal');
grid on; xlim([-90 90]); ylim([-60 2]);
xlabel('angle from broadside (deg)'); ylabel('normalised power (dB)');
title(sprintf('DOA spectra, %d-element ULA at %.1f GHz, SNR = %d dB', N, f/1e9, SNR_dB));
legend('beamscan (Bartlett)','MVDR / Capon','MUSIC','Location','southwest');

figure('Name','Array pattern - unsteered vs steered','Color','w');
plot(scan, dB(G_unsteered), 'LineWidth', 1.4); hold on;
plot(scan, dB(G_steered),   'LineWidth', 1.4);
xline(theta_true, 'k--', 'source', 'LabelOrientation','horizontal');
grid on; xlim([-90 90]); ylim([-40 2]);
xlabel('angle from broadside (deg)'); ylabel('array response (dB)');
title('Main lobe moves onto the source once the weights are applied');
legend('unsteered (w = 1/N)', sprintf('steered to %.1f deg', theta_hat), ...
       'Location','southwest');

%% ------------------------------------------------------------------------
%  12. Experiments to run next (these are the weekly-report material)
%  ------------------------------------------------------------------------
% Change one thing at a time and record what happens.
%
%  a) Sweep the source angle. Set theta_true to each of
%         -60 -45 -30 -15 0 15 30 45 60
%     and record  error = theta_est - theta_true  for all three algorithms.
%     Report mean absolute error and RMSE. Expect the error to GROW toward
%     +/-90 deg: near endfire, sin(theta) flattens out, so a big change in
%     angle produces almost no change in phase.
%
%  b) Sweep SNR from -10 dB to 30 dB. Find where each algorithm breaks.
%     MUSIC usually wins at high SNR and fails first at low SNR.
%
%  c) Change N to 8 and 16. Beamwidth is roughly 102/(N*d/lambda) degrees,
%     so doubling the elements roughly halves the beamwidth.
%
%  d) GRATING LOBES - the important one for justifying lambda/2.
%     Set d = lambda and re-run. A second, equally tall lobe appears in the
%     pattern and the DOA estimator can no longer tell which one is real.
%     Screenshot that. It is the cleanest possible proof of why we chose
%     25.9 mm and not something larger.
%
%  e) Two sources. Build X with two steering vectors added together and set
%     L = 2. Walk them closer and closer and find the separation at which
%     Bartlett merges them into one bump while MUSIC still shows two.
%     That single plot is the whole argument for MUSIC.
%
%  f) Multipath. Add a second copy of the SAME source from a different angle
%     (a reflection, so the signals are coherent, not independent). Watch
%     MUSIC degrade - coherent sources break the subspace assumption. The fix
%     is spatial smoothing, which is a good stretch topic.
