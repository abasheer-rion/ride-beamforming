function Rfb = fb_average(R)
%FB_AVERAGE  Forward-backward averaging, the multipath fix that fits a 2x2.
%
%   Rfb = (R + J*conj(R)*J) / 2, with J the exchange matrix (ones on the
%   anti-diagonal).
%
%   A coherent reflection makes R rank deficient, which is what breaks
%   MUSIC. Flipping the array through its centre and conjugating gives a
%   second look at the same sources with different relative phases, and
%   averaging the two restores the rank. It only works because the grid is
%   centro-symmetric: element k and element N+1-k are mirror images
%   (see ura_positions). It costs no elements, unlike spatial smoothing.

N   = size(R, 1);
J   = fliplr(eye(N));
Rfb = (R + J*conj(R)*J) / 2;
end
