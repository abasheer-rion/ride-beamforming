function w = steering_weights(pos, lambda, az0, el0)
%STEERING_WEIGHTS  Ideal continuous transmit weights that aim a beam at (az0, el0).
%
%   w = steering_weights(pos, lambda, az0, el0) returns one unit-magnitude
%   weight per element, w(n) = conj(a(n)), the phase that pre-compensates
%   element n's travel-time delay to (az0, el0) (docs/theory.md, section 9).
%   Feeding the array with these weights puts every element back in phase
%   at that direction, on transmit, the same way a(az0, el0) brings a
%   receive signal from that direction into phase.
%
%   This is the "aim" half of beamforming. Pair it with quantize_phase to
%   see what a real switched phase shifter gives up against this ideal.

a = ura_steering(pos, lambda, az0, el0);   % N x 1
w = conj(a);
end
