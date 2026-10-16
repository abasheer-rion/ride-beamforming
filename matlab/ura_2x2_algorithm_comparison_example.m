%% One example: compare beamscan, MVDR, and MUSIC on the same 2x2 data
% Uses the diagonal 10 degree layout from ura_2x2_two_source.m:
% azimuth/elevation (-5,-5) and (+5,+5), 14.1 degrees apart.
% One 200 snapshot realization is shown. This is an illustration, not a trial average.

clear; close all;
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));
repo = fileparts(here);

prm = ride_params();
pos = ura_positions(2, 2, prm.d);
source_az = [-5 5];
source_el = [-5 5];
source_sep = angular_error(source_az(1), source_el(1), source_az(2), source_el(2));
Asrc = ura_steering(pos, prm.lambda, source_az, source_el);

rng(12);
X = simulate_array_data(Asrc, prm.K, 20);
R = (X * X') / prm.K;

% Sweep candidate directions along the diagonal through the two sources.
diagonal = -60:0.1:60;
A = ura_steering(pos, prm.lambda, diagonal/sqrt(2), diagonal/sqrt(2));
methods = {'beamscan', 'mvdr', 'music'};
labels = {'Beamscan (conventional beamforming)', 'MVDR', 'MUSIC'};
colors = {[0.14 0.48 0.75], [0.88 0.36 0.16], [0.95 0.72 0.18]};
Pdb = zeros(numel(methods), numel(diagonal));
for k = 1:numel(methods)
    P = doa_spectrum(R, A, methods{k}, 2);
    Pdb(k,:) = max(10*log10(P / max(P)), -40);
end

fig = figure('Name','2x2 one data set algorithm comparison','Color','w', ...
             'Position',[100 100 1300 650]);
ax = axes(fig);
plot(ax, diagonal, Pdb(1,:), 'LineWidth',2.1,'Color',colors{1}); hold(ax,'on');
plot(ax, diagonal, Pdb(2,:), 'LineWidth',2.1,'Color',colors{2});
plot(ax, diagonal, Pdb(3,:), 'LineWidth',2.1,'Color',colors{3});
source_axis = [-5 5] * sqrt(2);
xline(ax, source_axis(1), ':','Color',[.3 .3 .3],'LineWidth',1.5);
xline(ax, source_axis(2), ':','Color',[.3 .3 .3],'LineWidth',1.5);
grid(ax,'on'); xlim(ax,[-60 60]); ylim(ax,[-40 2]);
xticks(ax,-60:20:60); yticks(ax,-40:10:0);
xlabel(ax,'Position along the diagonal through the source pair (degrees)');
ylabel(ax,'Relative spectrum (dB)');
title(ax,sprintf('2 by 2 array, two sources %.1f degrees apart, 20 dB, one data set',source_sep));
legend(ax, [labels {'True source directions'}], 'Location','southwest');
set(ax,'FontName','Arial','FontSize',13,'LineWidth',1);
exportgraphics(fig,fullfile(repo,'results','ura2x2_two_source_algorithm_spectra_one_example.png'),'Resolution',200);
fprintf('Sources: azimuth/elevation (-5,-5) and (+5,+5) degrees.\n');
fprintf('Actual angular separation: %.2f degrees. Snapshots: %d. SNR: 20 dB.\n',source_sep,prm.K);
fprintf('Saved results/ura2x2_two_source_algorithm_spectra_one_example.png\n');
