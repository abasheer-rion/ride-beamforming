function [az, el] = refine_peak(f, az, el, step)
%REFINE_PEAK  Zoom in on a peak that was found on a coarse grid.
%
%   [az, el] = refine_peak(f, az, el, step), where f(az, el) returns the
%   spectrum at vectors of angles. Each pass looks at a 21 x 21 patch
%   spanning one coarse step either side of the current best point, keeps
%   the tallest, and shrinks the patch ten times. Three passes take a
%   0.5 deg grid down to 0.0005 deg.
%
%   This is the fix for the "grid floored" caveat: on a 0.5 deg grid any
%   error below 0.25 deg reads as 0.00.

for pass = 1:3
    [A, E] = meshgrid(az + linspace(-step, step, 21), ...
                      el + linspace(-step, step, 21));
    E      = min(max(E, -90), 90);
    [~, k] = max(f(A(:), E(:)));
    az     = A(k);
    el     = E(k);
    step   = step / 10;
end
end
