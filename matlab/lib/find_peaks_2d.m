function [r, c] = find_peaks_2d(P, n_peaks)
%FIND_PEAKS_2D  Row and column of the tallest local maxima in a 2D map.
%
%   A point counts as a peak if it is at least as tall as all 8 of its
%   neighbours. Returns up to n_peaks of them, tallest first. Written out
%   by hand so the scripts need no Image Processing Toolbox.

[nr, nc] = size(P);
Q = -inf(nr + 2, nc + 2);
Q(2:end-1, 2:end-1) = P;
is_peak = true(nr, nc);
for dr = -1:1
    for dc = -1:1
        if dr == 0 && dc == 0, continue; end
        is_peak = is_peak & (P >= Q((2:end-1) + dr, (2:end-1) + dc));
    end
end
idx      = find(is_peak);
[~, ord] = sort(P(idx), 'descend');
idx      = idx(ord(1:min(n_peaks, end)));
[r, c]   = ind2sub([nr nc], idx);
end
