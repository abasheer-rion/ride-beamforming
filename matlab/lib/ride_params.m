function prm = ride_params()
%RIDE_PARAMS  The numbers every script shares, kept in one place.
%
%   prm = ride_params() returns a struct with the carrier, wavelength,
%   element spacing and snapshot count. Change a number here and every
%   2x2 script picks it up.

prm.c      = 299792458;      % [m/s] speed of light (exact)
prm.f      = 5.8e9;          % [Hz]  carrier
prm.lambda = prm.c / prm.f;  % [m]   51.688 mm
prm.d      = prm.lambda / 2; % [m]   25.844 mm, half a wavelength
prm.K      = 200;            % snapshots (time samples) per trial
end
