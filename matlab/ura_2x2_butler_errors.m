%% Experiment: Effect of Phase and Amplitude Errors on Butler Beams
% Objective: Compare ideal receiving beams and port selection with unequal
% phase offsets and losses in the four antenna-to-network signal paths.
% Setup: 2x2 array, 5.8 GHz, half-wavelength spacing, ideal elements,
% one far-field source, no noise or mutual coupling.
% Model: B_actual = B_ideal * D, where D represents four input-path errors.
% This is a simple feed-path sensitivity model, NOT a detailed model of
% imperfections inside individual hybrid couplers or phase shifters.
% Cases: ideal; phase only; loss only; phase and loss combined.
% Phase errors (degrees): [0, 10, -10, 20].
% Additional path losses (dB): [0, 1, 2, 3]. These are illustrative values,
% not measured hardware tolerances. They stay fixed during each angle scan.
% Procedure: Scan azimuth/elevation from -90 to 90 deg in 1 deg steps.
% Compare port-1 maps, all four peak directions, source port powers at
% (30,20) deg, and selected-port agreement with the ideal over a central
% scan region. Exclude ideal beam ties from the agreement calculation.
% Record: plots, peak-direction table, port-power table, and agreement table.
% No numerical findings are assumed before execution.
% Standalone script: no helper functions or toolboxes needed.

clear; clc; close all;
c = 299792458; f = 5.8e9; lambda = c/f; d = lambda/2;
y = [0;0;d;d]; z = [0;d;0;d];
Q = [1,-1j;1,1j]/sqrt(2);
B = kron(Q,Q);
phaseErrorDeg = [0;10;-10;20];
lossDB = [0;1;2;3];
names = ["Ideal";"Phase only";"Loss only";"Phase and loss"];
weights = [ones(4,1), exp(1j*pi/180*phaseErrorDeg), ...
    10.^(-lossDB/20), ...
    10.^(-lossDB/20).*exp(1j*pi/180*phaseErrorDeg)];
assert(norm(B'*B-eye(4),'fro') < 1e-12);
assert(all(abs(weights(:)) <= 1+1e-12)); % No artificial amplification

angles = -90:1:90;
[AZ,EL] = meshgrid(angles,angles);
A = exp(1j*2*pi/lambda*(y*(cosd(EL(:)).*sind(AZ(:))).' ...
    + z*sind(EL(:)).'));
azSource = 30; elSource = 20;
a = exp(1j*2*pi/lambda*(y*cosd(elSource)*sind(azSource) ...
    + z*sind(elSource)));
idealP = abs(B*A).^2;
[~,idealWinner] = max(idealP,[],1);
sortedP = sort(idealP,1,'descend');
% Agreement is sampled over angles, not over random trials or solid angle.
mask = abs(AZ(:)).' <= 60 & abs(EL(:)).' <= 60 ...
    & (sortedP(1,:)-sortedP(2,:) > 1e-9);
sourcePower = zeros(4,4);
peakAz = zeros(4,4); peakEl = zeros(4,4); peakPower = zeros(4,4);
agreement = zeros(4,1); selectedPort = zeros(4,1);
maps = zeros(numel(angles),numel(angles),4);
for k = 1:4
    M = B*diag(weights(:,k));
    P = abs(M*A).^2;
    sourcePower(:,k) = abs(M*a).^2;
    [~,selectedPort(k)] = max(sourcePower(:,k));
    [~,winner] = max(P,[],1);
    agreement(k) = 100*mean(winner(mask)==idealWinner(mask));
    maps(:,:,k) = reshape(P(1,:),size(AZ));
    for port = 1:4
        [peakPower(port,k),idx] = max(P(port,:));
        peakAz(port,k) = AZ(idx); peakEl(port,k) = EL(idx);
    end
end
assert(max(abs(sourcePower(:,1)- ...
    [3.7503;0.24077;0.0084262;0.00054096])) < 5e-5);

portPowerTable = table((1:4).',sourcePower(:,1),sourcePower(:,2), ...
    sourcePower(:,3),sourcePower(:,4),'VariableNames', ...
    {'Port','Ideal','PhaseOnly','LossOnly','PhaseAndLoss'});
summaryTable = table(names,selectedPort,agreement,sum(sourcePower,1).', ...
    'VariableNames',{'Case','SourceSelectedPort', ...
    'IdealPortAgreementPercent','TotalSourceOutputPower'});
peakTable = table(repelem(names,4),repmat((1:4).',4,1), ...
    peakAz(:),peakEl(:),peakPower(:),'VariableNames', ...
    {'Case','Port','PeakAz_deg','PeakEl_deg','PeakPower'});
disp('Source at az=30 deg, el=20 deg; power is normalized, not watts:');
disp(portPowerTable); disp(summaryTable); disp(peakTable);

fig1 = figure('Color','w');
tiledlayout(2,2,'TileSpacing','compact');
for k = 1:4
    ax = nexttile;
    imagesc(ax,angles,angles,maps(:,:,k)); axis(ax,'xy');
    clim(ax,[0 4]); colorbar(ax);
    xlabel(ax,'Azimuth (deg)'); ylabel(ax,'Elevation (deg)');
    title(ax,names(k),'Color','k');
    set(ax,'Color','w','XColor','k','YColor','k');
end
colormap(fig1,parula);
sgtitle('Port 1 receiving power: same scale for every case','Color','k');
fig2 = figure('Color','w'); ax = axes(fig2);
bar(ax,1:4,sourcePower); grid(ax,'on');
xlabel(ax,'Beam port'); ylabel(ax,'Normalized output signal power');
title(ax,'Source at azimuth 30 deg, elevation 20 deg','Color','k');
legend(ax,names,'Location','best');
set(ax,'Color','w','XColor','k','YColor','k','XTick',1:4);

outDir = fullfile(fileparts(mfilename('fullpath')),'butler_error_results');
if ~exist(outDir,'dir'), mkdir(outDir); end
writetable(portPowerTable,fullfile(outDir,'port_powers.csv'));
writetable(summaryTable,fullfile(outDir,'summary.csv'));
writetable(peakTable,fullfile(outDir,'beam_peaks.csv'));
exportgraphics(fig1,fullfile(outDir,'port1_error_maps.png'),'Resolution',300);
exportgraphics(fig2,fullfile(outDir,'source_port_powers.png'),'Resolution',300);
save(fullfile(outDir,'experiment.mat'),'phaseErrorDeg','lossDB', ...
    'weights','B','f','d','portPowerTable','summaryTable','peakTable');
fprintf('Saved results in: %s\n',outDir);
% Interpretation reminders:
% A source can keep the same winning port even if its beam pattern changes.
% Unequal losses reduce total output power; phase-only input errors preserve
% total power in this lossless model but redistribute it between ports.
% Port agreement is NOT exact-angle accuracy, and depends on the scan region.
