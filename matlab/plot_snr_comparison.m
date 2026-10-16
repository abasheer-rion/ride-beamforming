%% Plot the saved paired SNR comparison without rerunning simulations
here = fileparts(mfilename('fullpath'));
repo = fileparts(here);
T = readtable(fullfile(repo, 'experiments', 'snr-all-arrays-all-algorithms.csv'));
arrays = {'ULA', '2x2', '4x4'};
methods = {'beamscan', 'mvdr', 'music'};
labels = {'Beamscan', 'MVDR', 'MUSIC'};
colors = [0.12 0.39 0.72; 0.85 0.33 0.10; 0.20 0.58 0.34];
snrs = unique(T.snr_db)';

fig = figure('Name', 'SNR comparison by array', 'Color', 'w', ...
    'Position', [100 100 1450 900]);
t = tiledlayout(fig, 3, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
for ai = 1:numel(arrays)
    R = T(strcmp(T.array, arrays{ai}), :);
    ax1 = nexttile(t, 2*ai-1); hold(ax1, 'on');
    ax2 = nexttile(t, 2*ai); hold(ax2, 'on');
    for mi = 1:numel(methods)
        M = R(strcmp(R.algorithm, methods{mi}), :);
        [~, order] = sort(M.snr_db);
        plot(ax1, M.snr_db(order), M.rmse_deg(order), '-o', ...
            'Color', colors(mi,:), 'LineWidth', 1.8, 'MarkerSize', 4, ...
            'DisplayName', labels{mi});
        plot(ax2, M.snr_db(order), M.gross_fail_pct(order), '-o', ...
            'Color', colors(mi,:), 'LineWidth', 1.8, 'MarkerSize', 4, ...
            'DisplayName', labels{mi});
    end
    for ax = [ax1 ax2]
        grid(ax, 'on'); box(ax, 'on');
        xlim(ax, [min(snrs) max(snrs)]);
        xticks(ax, -25:5:30);
        ax.FontSize = 10;
    end
    ylabel(ax1, sprintf('%s array\nRMSE (degrees)', arrays{ai}));
    ylabel(ax2, 'Trials >5° wrong (%)');
    xlabel(ax1, 'SNR (dB)'); xlabel(ax2, 'SNR (dB)');
    if ai == 1
        title(ax1, 'Direction error'); title(ax2, 'Gross-miss rate');
        legend(ax1, 'Location', 'northeast');
    end
    ylim(ax2, [0 100]);
end
title(t, 'Same noisy trials scored by beamscan, MVDR, and MUSIC (300 trials per SNR)');
exportgraphics(fig, fullfile(repo, 'results', ...
    'snr-all-arrays-all-algorithms.png'), 'Resolution', 200);
