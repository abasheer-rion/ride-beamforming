%% 5.8 GHz four-element ULA - same problem, using Phased Array System Toolbox
%
% RIDE Fall 2026 - RF Signal Direction Finder and Beam Steering System
%
% Run ula_5p8GHz_first_principles.m first. This file solves the identical
% problem with toolbox objects. If the two give the same angle and the same
% pattern, you have proved to yourself that the toolbox is doing exactly the
% math in the other file - no magic.
%
% ANGLE CONVENTION (read this, it is the single most common source of a wrong
% answer): the toolbox works in [azimuth; elevation] degrees. A phased.ULA is
% laid out along the y-axis, and azimuth is measured from the x-axis (which is
% broadside) toward y. So for a ULA in the x-y plane, azimuth here means the
% same thing as theta-from-broadside in the hand-written file. Elevation 0.

clear; close all; clc;

if isempty(ver('phased'))
    error(['Phased Array System Toolbox is not installed. ' ...
           'Re-run the MathWorks installer and tick it, or run ' ...
           'ula_5p8GHz_first_principles.m which needs no toolboxes.']);
end

%% 1. Array
c      = physconst('LightSpeed');
fc     = 5.8e9;
lambda = c/fc;
N      = 4;

element = phased.IsotropicAntennaElement('FrequencyRange',[1e9 10e9]);
array   = phased.ULA('NumElements',N, ...
                     'ElementSpacing',lambda/2, ...
                     'Element',element);

fprintf('lambda = %.2f mm, spacing = %.2f mm\n', lambda*1e3, lambda/2*1e3);

% Look at the geometry the toolbox actually built - element positions should
% match p = [-1.5d -0.5d +0.5d +1.5d] from the hand-written file.
disp('element positions (m):'); disp(getElementPosition(array));

%% 2. Received data
ang_true = [30; 0];          % [azimuth; elevation] deg
K        = 200;
SNR_dB   = 20;
rng(0);

s = (randn(K,1) + 1j*randn(K,1))/sqrt(2);           % K x 1 source samples
X = collectPlaneWave(array, s, ang_true, fc, c);    % K x N received data

noise_power = 10^(-SNR_dB/10);
X = X + sqrt(noise_power/2)*(randn(size(X)) + 1j*randn(size(X)));

% NOTE the orientation: toolbox objects want data as (snapshots x elements),
% the opposite of the N x K convention in the hand-written file. Getting this
% backwards is the classic first bug.

%% 3. Steering vector - the toolbox version of a(theta)
sv     = phased.SteeringVector('SensorArray',array,'PropagationSpeed',c);
a_true = sv(fc, ang_true);
fprintf('adjacent element phase difference: %.2f deg  (expect 90)\n', ...
        rad2deg(angle(a_true(2)/a_true(1))));

%% 4. DOA estimation
scan = -90:0.1:90;

beamscan = phased.BeamscanEstimator('SensorArray',array, ...
    'OperatingFrequency',fc,'PropagationSpeed',c, ...
    'ScanAngles',scan,'DOAOutputPort',true,'NumSignals',1);
[~, ang_beamscan] = beamscan(X);

mvdr = phased.MVDREstimator('SensorArray',array, ...
    'OperatingFrequency',fc,'PropagationSpeed',c, ...
    'ScanAngles',scan,'DOAOutputPort',true,'NumSignals',1);
[~, ang_mvdr] = mvdr(X);

music = phased.MUSICEstimator('SensorArray',array, ...
    'OperatingFrequency',fc,'PropagationSpeed',c, ...
    'ScanAngles',scan,'DOAOutputPort',true, ...
    'NumSignalsSource','Property','NumSignals',1);
[~, ang_music] = music(X);

fprintf('\n--- Direction of arrival ---\n');
fprintf('true      : %+7.2f deg\n', ang_true(1));
fprintf('beamscan  : %+7.2f deg\n', ang_beamscan);
fprintf('MVDR      : %+7.2f deg\n', ang_mvdr);
fprintf('MUSIC     : %+7.2f deg\n', ang_music);

figure('Name','Toolbox DOA spectra','Color','w');
plotSpectrum(beamscan); hold on;
plotSpectrum(music);
legend('beamscan','MUSIC'); grid on;
title('Spatial spectrum - compare against the hand-written version');

%% 5. Beamforming - steer onto the estimate
w_steered   = sv(fc, [ang_music; 0]);
w_unsteered = ones(N,1);

figure('Name','Array pattern - unsteered vs steered','Color','w');
pattern(array, fc, -90:0.5:90, 0, ...
        'PropagationSpeed', c, 'Type','powerdb', ...
        'CoordinateSystem','rectangular', 'Weights', w_unsteered);
hold on;
pattern(array, fc, -90:0.5:90, 0, ...
        'PropagationSpeed', c, 'Type','powerdb', ...
        'CoordinateSystem','rectangular', 'Weights', w_steered);
legend('unsteered', sprintf('steered to %.1f deg', ang_music));
title('Main lobe on the source');

% Polar version - this is the plot that looks best in a presentation
figure('Name','Steered beam, polar','Color','w');
pattern(array, fc, -180:180, 0, ...
        'PropagationSpeed', c, 'Type','powerdb', ...
        'CoordinateSystem','polar', 'Weights', w_steered);
title(sprintf('%d-element ULA at %.1f GHz steered to %.1f deg', N, fc/1e9, ang_music));

%% 6. Useful extras once the above runs
%
%  - phased.PhaseShiftBeamformer  : the beamformer as a system object, i.e.
%    what the hardware actually implements with phase shifters.
%  - phased.MVDRBeamformer        : adaptive version, nulls an interferer.
%    Add a second source at a different angle and compare the two beamformers'
%    output SINR. That comparison is a strong final-report result.
%  - beamwidth(array, fc)         : numeric 3 dB beamwidth, good for a table.
%  - Replace phased.IsotropicAntennaElement with a real element once Antenna
%    Toolbox is in play:
%        ant = design(patchMicrostrip, fc);
%        element = ant;   % then rebuild the ULA with it
%    This is the bridge from the simulation to the physical four-patch array,
%    and it is where the two tracks of the project meet.
