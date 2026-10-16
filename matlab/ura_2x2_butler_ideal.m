%% Ideal 2D Butler network for a 2x2 receiving array
clear; close all;

here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'lib'));

%% 1. Antenna array
prm = ride_params();
pos = ura_positions(2, 2, prm.d);

%% 2. Ideal quadrature stage
% Each row combines two antenna signals with a different phase.
H = [1, -1j;
     1,  1j] / sqrt(2);

% Combine stages along y and z.
% kron matches your antenna ordering: z changes first.
B = kron(H, H);

% A lossless ideal network should preserve total power.
fprintf('Lossless-model check: %.2e\n', ...
    norm(B' * B - eye(4), 'fro'));

%% 3. Incoming source directions: front hemisphere
az = -90:1:90;
el = -90:1:90;
[AZ, EL] = meshgrid(az, el);

% Each column is the four antenna responses for one direction.
A = ura_steering(pos, prm.lambda, AZ(:), EL(:));

%% 4. Signals and powers at the four beam ports
Y = B * A;
P = abs(Y).^2;

% Shared reference: ideal maximum power at one port is 4.
% This is normalized power, not watts or dBm.
P_dB = 10 * log10(max(P / 4, 1e-6));

%% 5. Plot each receiving beam
figure('Color', 'w');
tiledlayout(2, 2, 'TileSpacing', 'compact');

fprintf('\nPreferred direction of each beam port:\n');

for port = 1:4
    [peak_power, index] = max(P(port, :));
    peak_az = AZ(index);
    peak_el = EL(index);

    fprintf('Port %d: azimuth %+.1f deg, elevation %+.1f deg\n', ...
        port, peak_az, peak_el);

    nexttile;
    imagesc(az, el, reshape(P_dB(port, :), size(AZ)));
    set(gca, 'YDir', 'normal');
    clim([-30 0]);
    colorbar;
    hold on;

    plot(peak_az, peak_el, 'wo', ...
        'MarkerSize', 8, 'LineWidth', 1.5);

    xlabel('Incoming source azimuth (degrees)');
    ylabel('Incoming source elevation (degrees)');
    title(sprintf('Beam port %d', port));
end

sgtitle('Ideal 2x2 Butler receiving beams');

%% 6. Example: one source, compare all four ports
source_az = 30;
source_el = 20;

a = ura_steering(pos, prm.lambda, source_az, source_el);
port_power = abs(B * a).^2;

[~, strongest_port] = max(port_power);

fprintf('\nSource at azimuth %.1f, elevation %.1f:\n', ...
    source_az, source_el);

disp(table((1:4)', port_power, ...
    'VariableNames', {'beam_port', 'relative_power'}));

fprintf('Strongest beam port: %d\n', strongest_port);

figure('Color', 'w');
bar(1:4, port_power);
xticks(1:4);
xlabel('Beam port');
ylabel('Relative output power');
title('Source at azimuth 30 deg, elevation 20 deg');
grid on;
