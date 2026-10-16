function g_db = array_pattern_db(w, A)
%ARRAY_PATTERN_DB  Transmit gain in dB, in every direction A was built for.
%
%   g_db = array_pattern_db(w, A) is the array factor AF(u) = sum_n w(n)*A(n,u),
%   the pattern the weights w actually radiate over A's directions (A is
%   normally scan.A from make_scan_grid). Normalised by the element count N,
%   the magnitude an ideal, unquantized, perfectly aimed weight vector
%   reaches on-axis, so 0 dB means "as good as the ideal continuous beam".

N    = numel(w);
AF   = w.' * A;
g_db = 20*log10(abs(AF)/N + eps);
end
