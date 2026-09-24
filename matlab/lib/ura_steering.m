function A = ura_steering(pos, lambda, az, el)
%URA_STEERING  Steering vectors: the phase pattern a source leaves on the array.
%
%   A = ura_steering(pos, lambda, az, el) returns one column per direction.
%   az and el are in degrees and can be vectors of the same length.
%
%   A source at azimuth az and elevation el arrives along the unit vector
%
%       u = [cos(el)cos(az); cos(el)sin(az); sin(el)]
%
%   and element n, sitting at position p_n, picks up an extra phase of
%   (2*pi/lambda) * dot(p_n, u). For the grid in the y-z plane that is
%
%       (2*pi/lambda) * ( y_n*cos(el)*sin(az) + z_n*sin(el) )
%
%   which is the 1D formula from the ULA script, once per axis
%   (docs/theory.md, section 9). Same sign convention as the ULA script.

az = az(:).';
el = el(:).';
u  = [cosd(el).*cosd(az); cosd(el).*sind(az); sind(el)];   % 3 x M
A  = exp(1j * (2*pi/lambda) * (pos.' * u));                % N x M
end
