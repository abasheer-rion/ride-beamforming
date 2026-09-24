function out = single_source_trials(pos, prm, scan, az, el, snr_db, n_trials)
%SINGLE_SOURCE_TRIALS  Many noisy trials of one source, scored for MUSIC.
%
%   out = single_source_trials(pos, prm, scan, az, el, snr_db, n_trials)
%
%   Each trial: simulate K snapshots, build R, run MUSIC on the coarse
%   scan grid, then zoom in on the peak with refine_peak. Both answers are
%   scored, so the output shows the old grid-limited number next to the
%   real error.
%
%   out fields (degrees unless noted):
%     rmse_az_coarse, rmse_el_coarse   on the scan grid (the old method)
%     rmse_az_fine,   rmse_el_fine     after zooming in
%     rmse_angle_fine                  true pointing error after zooming
%     fails_pct                        % of trials off by more than 5 deg

a   = ura_steering(pos, prm.lambda, az, el);
err = zeros(n_trials, 6);   % az_c el_c az_f el_f ang_c ang_f
for t = 1:n_trials
    X = simulate_array_data(a, prm.K, snr_db);
    R = (X * X') / prm.K;

    P = doa_spectrum(R, scan.A, 'music', 1);
    [azc, elc] = scan_peaks(scan, P, 1);

    f = @(aa, ee) doa_spectrum(R, ura_steering(pos, prm.lambda, aa, ee), 'music', 1);
    [azf, elf] = refine_peak(f, azc, elc, scan.step);

    err(t, :) = [azc - az, elc - el, azf - az, elf - el, ...
                 angular_error(azc, elc, az, el), angular_error(azf, elf, az, el)];
end

rms = @(x) sqrt(mean(x.^2));
out.rmse_az_coarse  = rms(err(:, 1));
out.rmse_el_coarse  = rms(err(:, 2));
out.rmse_az_fine    = rms(err(:, 3));
out.rmse_el_fine    = rms(err(:, 4));
out.rmse_angle_fine = rms(err(:, 6));
out.fails_pct       = 100 * mean(err(:, 5) > 5);
end
