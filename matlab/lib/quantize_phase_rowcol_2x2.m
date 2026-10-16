function wq = quantize_phase_rowcol_2x2(w_ideal, n_bits)
%QUANTIZE_PHASE_ROWCOL_2X2  Quantize steering phase the way two shared
%switched-line networks, not four independent per-element shifters, can.
%
%   wq = quantize_phase_rowcol_2x2(w_ideal, n_bits) models the cheapest
%   switched-line build: one n_bits switched delay line shared by both
%   "y+" elements (the row shifter), one shared by both "z+" elements (the
%   column shifter), each an n_bits x 2 SPDT switch count on its own. The
%   "y-,z-" element is the reference and gets neither. The "y+,z+" element
%   gets both switched delays added, the same way its feed physically
%   passes through both networks. Total switches: 2*n_bits for the whole
%   2x2 array, against 4*n_bits for a shifter on every element.
%
%   quantize_phase.m quantizes every element's phase independently, which
%   needs that per-element hardware; this is what two shared lines actually
%   buy you instead, at a quarter the switch count.
%
%   w_ideal is a 4 x 1 weight vector ordered the way ura_positions(2,2,d)
%   numbers elements: 1 (y-,z-) reference, 2 (y-,z+) column side,
%   3 (y+,z-) row side, 4 (y+,z+) both.

wrap = @(x) mod(x + pi, 2*pi) - pi;
step = 2*pi / 2^n_bits;

ref   = angle(w_ideal(1));
d_col = wrap(angle(w_ideal(2)) - ref);   % continuous target, column shifter
d_row = wrap(angle(w_ideal(3)) - ref);   % continuous target, row shifter

q_col = round(d_col / step) * step;      % nearest state the switches can hit
q_row = round(d_row / step) * step;

phase = [ref; ref + q_col; ref + q_row; ref + q_row + q_col];
wq    = abs(w_ideal) .* exp(1j * phase);
end
