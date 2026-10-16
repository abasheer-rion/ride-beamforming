%% 2x2 URA: steering with two shared switched-line shifters, lowest switch count
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
%
% ura_2x2_beam_steering.m asks what a phase shifter on every element gives
% up against the ideal, continuous weight. That needs four shifters. This
% script asks what the cheapest real build gives up: ONE switched-line
% shifter shared by the "y+" elements (row) and ONE shared by the "z+"
% elements (column), per quantize_phase_rowcol_2x2. Total switches for the
% whole array: 2 * n_bits, against 4 * n_bits for a shifter per element.
%
% Default is 2-bit (90 and 180 deg states, four states per shifter): the
% lowest-budget build, about 4 SPDT switches total for the array (plus
% spares). Line lengths for 5.8 GHz FR-4: docs/rf-quick-reference.md.
%
% Output:  experiments/ura-2x2-switched-line-steering.csv
%          results/ura2x2_switched_line_steering.png

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);

%% Settings: change these, rerun, compare
az_list   = -60:10:60;   % [deg] target steering azimuths
el_target = 20;          % [deg] target elevation, held fixed
bit_list  = [2 3 4];     % switched-line bits per shifter; 2 is the budget build
grid_deg  = 0.5;         % pattern search grid

%% Run
prm  = ride_params();
pos  = ura_positions(2, 2, prm.d);
scan = make_scan_grid(pos, prm.lambda, grid_deg);

rows = {};
fprintf('Switched-line steering, 2x2 URA, el %d deg target, two shared shifters\n\n', el_target);
fprintf('   az    bits   topology     pointing err (deg)   peak loss (dB)\n');
for k = 1:numel(az_list)
    az0     = az_list(k);
    w_ideal = steering_weights(pos, prm.lambda, az0, el_target);

    for b = bit_list
        w_elem   = quantize_phase(w_ideal, b);              % shifter per element (upper bound)
        w_rowcol = quantize_phase_rowcol_2x2(w_ideal, b);    % two shared shifters (the budget build)

        [err_e, loss_e] = pattern_peak_error(w_elem,   scan, az0, el_target);
        [err_r, loss_r] = pattern_peak_error(w_rowcol, scan, az0, el_target);

        rows{end+1} = [az0, el_target, b, 0, err_e, loss_e]; %#ok<AGROW>
        rows{end+1} = [az0, el_target, b, 1, err_r, loss_r]; %#ok<AGROW>
        fprintf('  %+4d    %d-bit   per-element    %8.4f           %8.4f\n', az0, b, err_e, loss_e);
        fprintf('  %+4d    %d-bit   row/col (x2)   %8.4f           %8.4f\n', az0, b, err_r, loss_r);
    end
end

%% Save the numbers
T = array2table(vertcat(rows{:}), 'VariableNames', ...
    {'az_target_deg', 'el_target_deg', 'bits', 'is_rowcol', 'pointing_err_deg', 'peak_loss_db'});
writetable(T, fullfile(repo, 'experiments', 'ura-2x2-switched-line-steering.csv'));

%% Plot: row/col shifters against a shifter-per-element, one line per bit depth
fig = figure('Name', '2x2 switched-line steering', 'Color', 'w', 'Position', [100 100 900 400]);
theme(fig, 'light');

subplot(1,2,1); hold on;
for b = bit_list
    sel_e = T.bits == b & T.is_rowcol == 0;
    sel_r = T.bits == b & T.is_rowcol == 1;
    plot(T.az_target_deg(sel_e), T.pointing_err_deg(sel_e), ':o', 'LineWidth', 1.1, ...
         'DisplayName', sprintf('%d-bit, per-element', b));
    plot(T.az_target_deg(sel_r), T.pointing_err_deg(sel_r), '-s', 'LineWidth', 1.4, ...
         'DisplayName', sprintf('%d-bit, row/col (x2 switches)', b));
end
grid on; xlabel('target azimuth (deg)'); ylabel('pointing error (deg)');
title('Where the beam actually lands'); legend('Location', 'north', 'FontSize', 7); xlim([-65 65]);

subplot(1,2,2); hold on;
for b = bit_list
    sel_e = T.bits == b & T.is_rowcol == 0;
    sel_r = T.bits == b & T.is_rowcol == 1;
    plot(T.az_target_deg(sel_e), T.peak_loss_db(sel_e), ':o', 'LineWidth', 1.1, ...
         'DisplayName', sprintf('%d-bit, per-element', b));
    plot(T.az_target_deg(sel_r), T.peak_loss_db(sel_r), '-s', 'LineWidth', 1.4, ...
         'DisplayName', sprintf('%d-bit, row/col (x2 switches)', b));
end
grid on; xlabel('target azimuth (deg)'); ylabel('peak gain loss (dB)');
title('What the cheaper build costs'); legend('Location', 'north', 'FontSize', 7); xlim([-65 65]);

exportgraphics(fig, fullfile(repo, 'results', 'ura2x2_switched_line_steering.png'), 'Resolution', 200);
fprintf('\nSaved experiments/ura-2x2-switched-line-steering.csv and results/ura2x2_switched_line_steering.png\n');
