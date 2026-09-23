function ok = two_sources_resolved(az_hat, el_hat, az_true, el_true)
%TWO_SOURCES_RESOLVED  Did the estimator find BOTH sources?
%
%   Same strict rule as the linear-array sweep: there must be two separate
%   peaks, and each true source must have its own peak within a third of
%   the true separation. One fat blob, or two peaks near the same source,
%   does not count.

ok = false;
if numel(az_hat) < 2, return; end
tol = angular_error(az_true(1), el_true(1), az_true(2), el_true(2)) / 3;
e   = @(i, j) angular_error(az_hat(i), el_hat(i), az_true(j), el_true(j));
ok  = max(e(1,1), e(2,2)) <= tol || max(e(1,2), e(2,1)) <= tol;
end
