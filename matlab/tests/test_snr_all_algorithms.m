function tests = test_snr_all_algorithms
% End-to-end regression tests for the paired SNR experiment.
tests = functiontests(localfunctions);
end

function testSweepCoverageAndRepeatability(testCase)
repo = fileparts(fileparts(fileparts(mfilename('fullpath'))));
script = fullfile(repo, 'matlab', 'ura_snr_all_algorithms.m');
csvPath = fullfile(repo, 'experiments', 'snr-all-arrays-all-algorithms.csv');

evalc('run(script);');
results = readtable(csvPath);

verifyEqual(testCase, height(results), 108);
verifyEqual(testCase, unique(results.array), {'2x2'; '4x4'; 'ULA'});
verifyEqual(testCase, unique(results.snr_db), (-25:5:30)');
verifyEqual(testCase, unique(results.algorithm), {'beamscan'; 'music'; 'mvdr'});
verifyTrue(testCase, all(results.n_trials == 300));
verifyTrue(testCase, all(isfinite(results.rmse_deg)));
verifyTrue(testCase, all(results.gross_fail_pct >= 0 & results.gross_fail_pct <= 100));
end

function testObservedFiveDegreeMissThresholds(testCase)
repo = fileparts(fileparts(fileparts(mfilename('fullpath'))));
results = readtable(fullfile(repo, 'experiments', ...
    'snr-all-arrays-all-algorithms.csv'));

% Fixed seed makes the measured transition counts a reproducible regression.
verifyEqual(testCase, failures(results, 'ULA', -10), [28 30 25]);
verifyEqual(testCase, failures(results, 'ULA', -5), [0 0 0]);
verifyEqual(testCase, failures(results, '2x2', -5), [46 43 46]);
verifyEqual(testCase, failures(results, '2x2', 0), [0 0 0]);
verifyEqual(testCase, failures(results, '4x4', -15), [35 39 67]);
verifyEqual(testCase, failures(results, '4x4', -10), [0 0 0]);
end

function counts = failures(results, arrayName, snrDb)
methods = {'beamscan', 'mvdr', 'music'};
counts = zeros(1, numel(methods));
for k = 1:numel(methods)
    mask = strcmp(results.array, arrayName) & ...
        strcmp(results.algorithm, methods{k}) & results.snr_db == snrDb;
    counts(k) = results.gross_failures(mask);
end
end
