function scan = make_scan_grid(pos, lambda, step)
%MAKE_SCAN_GRID  Every (azimuth, elevation) pair the estimators will try.
%
%   scan = make_scan_grid(pos, lambda, step) covers azimuth and elevation
%   from -90 to +90 degrees in steps of `step` degrees and precomputes the
%   steering vector for every point, so each trial only does the cheap part.
%
%   The grid is laid out like an image: rows are elevation, columns are
%   azimuth. Use scan_peaks to turn a spectrum back into angles.

scan.az   = -90:step:90;
scan.el   = -90:step:90;
[AZ, EL]  = meshgrid(scan.az, scan.el);
scan.A    = ura_steering(pos, lambda, AZ(:), EL(:));
scan.size = size(AZ);
scan.step = step;
end
