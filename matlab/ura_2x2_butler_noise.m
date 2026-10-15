%% Experiment: Ideal Butler beam-selection reliability versus noise
% Objective: Measure how often the strongest measured beam matches the
% strongest noise-free beam for a fixed source at az=30 deg, el=20 deg.
% Setup: 5.8 GHz, 2x2 array in the y-z plane, half-wavelength spacing.
% Ideal elements and lossless 2-D quadrature network; no coupling or losses.
% Independent complex Gaussian noise is added at the four antenna inputs.
% SNR means signal power / noise power at EACH antenna.
% Procedure: Sweep SNR from -20 to 20 dB in 2 dB steps. At each SNR,
% perform 1000 independent trials, each containing 200 snapshots. Apply
% the fixed Butler transform, average squared magnitudes over snapshots,
% select the strongest port, and compare with the noise-free winner.
% Record: correct-selection percentage versus SNR, trial count and snapshot
% count. This measures beam selection, NOT exact-angle estimation.
% Expected trend only: reliability should improve as SNR increases.
% Actual results must come from running this script.
% Standalone: no toolboxes or repository helper functions required.

clear; clc; close all;
rng(42, 'twister');
f = 5.8e9;
c = 299792458;
lambda = c/f;
d = lambda/2;
az = 30; el = 20;
K = 200;
nTrials = 1000;
snrDB = (-20:2:20).';

% Antenna order: (y,z)=(0,0),(0,d),(d,0),(d,d).
% Positive receive phase convention, paired with this Butler transform.
y = [0; 0; d; d];
z = [0; d; 0; d];
a = exp(1j*2*pi/lambda*(y*cosd(el)*sind(az)+z*sind(el)));
% Rows of Q are the two quadrature mixing recipes along one array axis.
Q = [1, -1j; 1, 1j]/sqrt(2);
B = kron(Q,Q);
% Beam-port order: (+az,+el),(+az,-el),(-az,+el),(-az,-el).
idealPower = abs(B*a).^2;
[~, referencePort] = max(idealPower);
assert(norm(B'*B-eye(4),'fro') < 1e-12, 'Network is not unitary.');
assert(referencePort == 1, 'Unexpected reference port.');
fprintf('Noise-free reference port: %d\n', referencePort);
disp(table((1:4).', idealPower, 'VariableNames', {'Port','IdealPower'}));

correct = zeros(size(snrDB));
% Unit-amplitude narrowband source: signal power per antenna is 1.
signal = repmat(a,1,K);
for ii = 1:numel(snrDB)
    noisePower = 10^(-snrDB(ii)/10);
    for trial = 1:nTrials
        noise = sqrt(noisePower/2)*(randn(4,K)+1j*randn(4,K));
        beamSignals = B*(signal+noise);
        measuredPower = mean(abs(beamSignals).^2,2);
        [~, selectedPort] = max(measuredPower);
        correct(ii) = correct(ii)+(selectedPort == referencePort);
    end
end
successPercent = 100*correct/nTrials;
results = table(snrDB,correct,repmat(nTrials,size(snrDB)), ...
    repmat(K,size(snrDB)),successPercent, ...
    'VariableNames',{'SNR_dB','CorrectTrials','TotalTrials', ...
    'SnapshotsPerTrial','SuccessPercent'});
disp(results);

fig = figure('Color','w');
ax = axes(fig);
plot(ax,snrDB,successPercent,'o-','LineWidth',1.5);
grid(ax,'on'); ylim(ax,[0 105]);
xlabel(ax,'Per-antenna input SNR (dB)');
ylabel(ax,'Correct beam selections (%)');
title(ax,sprintf('Ideal Butler beam selection: K=%d, %d trials',K,nTrials));
set(ax,'Color','w','XColor','k','YColor','k');

% Save beside this script, regardless of MATLAB's Current Folder.
outDir = fullfile(fileparts(mfilename('fullpath')),'butler_noise_results');
if ~exist(outDir,'dir'), mkdir(outDir); end
writetable(results,fullfile(outDir,'butler_noise_results.csv'));
exportgraphics(fig,fullfile(outDir,'butler_noise_success.png'),'Resolution',300);
save(fullfile(outDir,'butler_noise_workspace.mat'), ...
    'results','idealPower','referencePort','B','az','el','f','d','K','nTrials');
fprintf('Results saved in: %s\n',outDir);
