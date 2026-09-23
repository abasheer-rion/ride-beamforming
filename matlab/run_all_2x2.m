function run_all_2x2()
%RUN_ALL_2X2  Regenerate every 2x2 number and plot in one go.
%
%   Runs each 2x2 script in turn. Every script has a fixed random seed, so
%   rerunning gives the same numbers. Writes CSVs to experiments/ and PNGs
%   to results/. Takes a few minutes, mostly the two-source sweep.

here    = fileparts(mfilename('fullpath'));
scripts = {'ura_2x2_single_source', 'ura_2x2_angle_sweep', 'ura_2x2_snr_sweep', ...
           'ura_2x2_two_source', 'ura_2x2_multipath'};
for k = 1:numel(scripts)
    fprintf('\n==================== %s ====================\n', scripts{k});
    t0 = tic;
    run_one(fullfile(here, [scripts{k} '.m']));
    fprintf('(%.0f s)\n', toc(t0));
end
end

function run_one(path)
% Each script gets its own workspace, so their "clear" cannot wipe ours.
run(path);
end
