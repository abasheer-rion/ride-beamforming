function pos = ura_positions(Ny, Nz, d)
%URA_POSITIONS  Element positions of a rectangular grid of antennas.
%
%   pos = ura_positions(Ny, Nz, d) puts Ny elements along y and Nz along z,
%   spaced d apart, centred on the origin. The array face is the y-z plane,
%   so broadside (straight ahead) is the +x axis.
%
%   pos is 3 x N, one column [x; y; z] per element, in metres.
%
%   Numbering runs down each column first. For the 2x2 that gives
%
%        z                element 2 (y-, z+)    element 4 (y+, z+)
%        ^
%        +--> y           element 1 (y-, z-)    element 3 (y+, z-)
%
%   so element k and element N+1-k are always mirror images through the
%   centre (1 with 4, 2 with 3). Forward-backward averaging relies on that.
%
%   ura_positions(4, 1, d) is the old four-element line (ULA) along y.

[zz, yy] = ndgrid(((0:Nz-1) - (Nz-1)/2) * d, ((0:Ny-1) - (Ny-1)/2) * d);
pos = [zeros(1, Ny*Nz); yy(:).'; zz(:).'];
end
