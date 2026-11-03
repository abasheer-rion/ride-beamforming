%% Read one listen sweep from the Nucleo and save it
%
% Sends SWEEP over the USB serial port and reads back the 64 rows the
% firmware prints (see firmware/README.md). Saves them to experiments/ and
% plots detector power against setting.
%
% Set port to the Nucleo's serial port: serialportlist("available") shows it.

port = "/dev/tty.usbmodem14203";
baud = 115200;

here = fileparts(mfilename('fullpath'));
repo = fileparts(here);

s = serialport(port, baud, "Timeout", 5);
configureTerminator(s, "CR/LF");
flush(s);
writeline(s, "SWEEP");

line = "";
while ~startsWith(line, "setting,")
    line = readline(s);
end
rows = zeros(64, 8);
for q = 1:64
    rows(q, :) = str2double(split(readline(s), ","))';
end
footer = readline(s);
clear s

T = array2table(rows, 'VariableNames', {'setting', 's1', 's2', 's3', 's4', 'counts', 'volts', 'dbm'});
name = sprintf('firmware-sweep-%s.csv', string(datetime('now', 'Format', 'yyyy-MM-dd-HHmmss')));
writetable(T, fullfile(repo, 'experiments', name));
fprintf('%s\nSaved experiments/%s\n', footer, name);

[~, best] = max(T.dbm);
fprintf('Strongest: setting %d, states %d %d %d %d, %.2f dBm\n', T.setting(best), ...
        T.s1(best), T.s2(best), T.s3(best), T.s4(best), T.dbm(best));

figure('Color', 'w');
stem(T.setting, T.dbm, 'filled');
grid on; xlabel('setting'); ylabel('detector (dBm)');
title('Listen sweep from the board');
