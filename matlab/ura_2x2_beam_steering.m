%% 2x2 URA: beam steering with a switched phase shifter, not an ideal weight
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
%
% Everything else in this folder answers "where is the source" (receive).
% This script is the other half: given a target direction, aim the array
% at it, the way ECS 2192's switched delay-line board actually would -
% a handful of discrete phase states per element, not a free continuous
% phase. Confirms the ideal, continuous weight points exactly on target
% with 0 dB loss (sanity check), then quantizes to 1, 2, 3 and 4-bit phase
% shifters (180, 90, 45, 22.5 deg steps) and measures what each gives up:
% how far off target the real peak lands, and how much peak gain it costs.
%
% Output:  experiments/ura-2x2-beam-steering.csv
%          results/ura2x2_beam_steering_quantization.png

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);

%% Settings: change these, rerun, compare
az_list   = -60:10:60;   % [deg] target steering azimuths
el_target = 20;          % [deg] target elevation, held fixed
bit_list  = [1 2 3 4];   % phase shifter bits to compare (180/90/45/22.5 deg steps)
grid_deg  = 0.5;         % pattern search grid

%% Run
prm  = ride_params();
pos  = ura_positions(2, 2, prm.d);
scan = make_scan_grid(pos, prm.lambda, grid_deg);

rows = {};
fprintf('Beam steering, 2x2 URA, el %d deg target, %d-point pattern grid\n\n', el_target, grid_deg);
fprintf('   az    bits   pointing err (deg)   peak loss (dB)\n');
for k = 1:numel(az_list)
    az0 = az_list(k);
    w_ideal = steering_weights(pos, prm.lambda, az0, el_target);

    % Sanity check: the continuous weight should land on target with ~0 dB loss.
    [err_ideal, loss_ideal] = pattern_peak_error(w_ideal, scan, az0, el_target);
    rows{end+1} = [az0, el_target, 0, err_ideal, loss_ideal]; %#ok<AGROW>
    fprintf('  %+4d    ideal      %8.4f           %8.4f\n', az0, err_ideal, loss_ideal);

    for b = bit_list
        w_q = quantize_phase(w_ideal, b);
        [err_q, loss_q] = pattern_peak_error(w_q, scan, az0, el_target);
        rows{end+1} = [az0, el_target, b, err_q, loss_q]; %#ok<AGROW>
        fprintf('  %+4d    %d-bit      %8.4f           %8.4f\n', az0, b, err_q, loss_q);
    end
end

%% Save the numbers
T = array2table(vertcat(rows{:}), 'VariableNames', ...
    {'az_target_deg', 'el_target_deg', 'bits', 'pointing_err_deg', 'peak_loss_db'});
writetable(T, fullfile(repo, 'experiments', 'ura-2x2-beam-steering.csv'));

%% Plot: pointing error and peak loss vs target azimuth, one line per bit depth
fig = figure('Name', '2x2 beam steering, quantized phase', 'Color', 'w', 'Position', [100 100 900 400]);
theme(fig, 'light');

subplot(1,2,1);
hold on;
for b = bit_list
    sel = T.bits == b;
    plot(T.az_target_deg(sel), T.pointing_err_deg(sel), '-o', 'LineWidth', 1.3, ...
         'DisplayName', sprintf('%d-bit (%.1f deg steps)', b, 360/2^b));
end
grid on; xlabel('target azimuth (deg)'); ylabel('pointing error (deg)');
title('Where the beam actually lands'); legend('Location', 'north'); xlim([-65 65]);

subplot(1,2,2);
hold on;
for b = bit_list
    sel = T.bits == b;
    plot(T.az_target_deg(sel), T.peak_loss_db(sel), '-s', 'LineWidth', 1.3, ...
         'DisplayName', sprintf('%d-bit', b));
end
grid on; xlabel('target azimuth (deg)'); ylabel('peak gain loss (dB)');
title('What quantization costs on-axis'); legend('Location', 'north'); xlim([-65 65]);

exportgraphics(fig, fullfile(repo, 'results', 'ura2x2_beam_steering_quantization.png'), 'Resolution', 200);
fprintf('\nSaved experiments/ura-2x2-beam-steering.csv and results/ura2x2_beam_steering_quantization.png\n');
