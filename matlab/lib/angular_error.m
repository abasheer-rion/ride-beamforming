function e = angular_error(az1, el1, az2, el2)
%ANGULAR_ERROR  True angle between two directions, in degrees.
%
%   Azimuth and elevation errors on their own can mislead (near the poles a
%   big azimuth error is a tiny miss), so pass/fail decisions use the
%   actual angle between the two pointing directions.

u = @(az, el) [cosd(el(:).').*cosd(az(:).'); cosd(el(:).').*sind(az(:).'); sind(el(:).')];
e = acosd(min(1, max(-1, sum(u(az1, el1) .* u(az2, el2), 1))));
end
