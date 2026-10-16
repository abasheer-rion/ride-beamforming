function [err_deg, loss_db] = pattern_peak_error(w, scan, az0, el0)
%PATTERN_PEAK_ERROR  Where a weight vector's pattern actually peaks, and the cost.
%
%   [err_deg, loss_db] = pattern_peak_error(w, scan, az0, el0) scores a set
%   of transmit weights against the direction they were aimed at: err_deg is
%   the true angle between the pattern's actual peak and (az0, el0); loss_db
%   is how many dB weaker that peak is than an ideal, unquantized, perfectly
%   aimed weight vector's on-axis gain (array_pattern_db normalises to 0 dB
%   for that case).

g_db     = array_pattern_db(w, scan.A);
[~, idx] = max(g_db);
[r, c]   = ind2sub(scan.size, idx);
err_deg  = angular_error(scan.az(c), scan.el(r), az0, el0);
loss_db  = -g_db(idx);
end
