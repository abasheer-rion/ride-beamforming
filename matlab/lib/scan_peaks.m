function [az, el] = scan_peaks(scan, P, n_peaks)
%SCAN_PEAKS  Read the n tallest peaks of a spectrum off as angles.
%
%   [az, el] = scan_peaks(scan, P, n_peaks) takes a spectrum computed on
%   scan.A and returns the azimuth and elevation (degrees, column vectors)
%   of its n_peaks tallest local maxima. Can return fewer if the map has
%   fewer peaks, which is how a merged blob shows up.

[r, c] = find_peaks_2d(reshape(P, scan.size), n_peaks);
az = reshape(scan.az(c), [], 1);
el = reshape(scan.el(r), [], 1);
end
