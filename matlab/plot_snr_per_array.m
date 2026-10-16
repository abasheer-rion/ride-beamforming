%% Make one readable paired SNR plot for each array size
here = fileparts(mfilename('fullpath'));
repo = fileparts(here);
T = readtable(fullfile(repo, 'experiments', 'snr-all-arrays-all-algorithms.csv'));
arrays = {'ULA', '2x2', '4x4'};
methods = {'beamscan', 'mvdr', 'music'};
labels = {'Beamscan', 'MVDR', 'MUSIC'};
colors = [0.12 0.39 0.72; 0.85 0.33 0.10; 0.20 0.58 0.34];

for ai = 1:numel(arrays)
    R = T(strcmp(T.array, arrays{ai}), :);
    fig = figure('Name', [arrays{ai} ' SNR results'], ...
        'Color', 'w', 'Position', [100 100 1500 650]);
    tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
    ax1 = nexttile; hold(ax1, 'on');
    ax2 = nexttile; hold(ax2, 'on');
    for mi = 1:numel(methods)
        M = R(strcmp(R.algorithm, methods{mi}), :);
        [~, order] = sort(M.snr_db);
        plot(ax1, M.snr_db(order), M.rmse_deg(order), '-o', ...
            'Color', colors(mi,:), 'LineWidth', 2, 'MarkerSize', 5, ...
            'DisplayName', labels{mi});
        plot(ax2, M.snr_db(order), M.gross_fail_pct(order), '-o', ...
            'Color', colors(mi,:), 'LineWidth', 2, 'MarkerSize', 5, ...
            'DisplayName', labels{mi});
    end
    for ax = [ax1 ax2]
        grid(ax, 'on'); box(ax, 'on');
        xlim(ax, [-25 30]); xticks(ax, -25:5:30); ax.FontSize = 12;
        xlabel(ax, 'SNR (dB)');
    end
    ylabel(ax1, 'Direction error (degrees)');
    title(ax1, [arrays{ai} ' angle error']);
    title(ax2, 'Trials more than 5 degrees wrong (%)');
    ylabel(ax2, 'Trials (%)'); ylim(ax2, [0 100]);
    legend(ax1, 'Location', 'southwest');
    sgtitle(sprintf('%s: 200 samples per trial, 300 trials per SNR', arrays{ai}));
    exportgraphics(fig, fullfile(repo, 'results', ...
        ['snr-' arrays{ai} '-all-algorithms.png']), 'Resolution', 200);
end
