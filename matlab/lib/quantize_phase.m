function wq = quantize_phase(w, n_bits)
%QUANTIZE_PHASE  Snap each weight's phase to the nearest switched phase state.
%
%   wq = quantize_phase(w, n_bits) models an n_bits phase shifter built from
%   switched delay lines: 2^n_bits equally spaced states around the circle,
%   180/90/45/22.5 degree steps for 1 to 4 bits (the states ECS 2192's
%   delay-line board switches between). Keeps each weight's magnitude and
%   rounds its phase to the nearest state.
%
%   n_bits = inf (or 0) returns w unchanged, the continuous ideal case.

if isinf(n_bits) || n_bits == 0
    wq = w;
    return;
end

step    = 2*pi / 2^n_bits;
phase_q = round(angle(w) / step) * step;
wq      = abs(w) .* exp(1j * phase_q);
end
