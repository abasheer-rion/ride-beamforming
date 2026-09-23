function P = doa_spectrum(R, A, method, L)
%DOA_SPECTRUM  Score every candidate direction. Tall score = likely source.
%
%   P = doa_spectrum(R, A, method, L)
%     R      N x N sample covariance, R = X*X'/K
%     A      N x M steering vectors, one per candidate direction
%     method 'beamscan', 'mvdr' or 'music'
%     L      number of sources assumed (MUSIC only)
%
%   Same three formulas as ula_5p8GHz_first_principles.m. None of them care
%   about the shape of the array, only about the steering vectors, which
%   is why the ULA code carries straight over to the grid.
%
%     beamscan  a'Ra / a'a        point a beam everywhere, measure power
%     mvdr      1 / (a' R^-1 a)   same, but null everything else
%     music     1 / |En' a|^2     how perpendicular a is to the noise

switch lower(method)
    case 'beamscan'
        P = real(sum(conj(A) .* (R*A), 1)) ./ real(sum(conj(A) .* A, 1));
    case 'mvdr'
        N  = size(R, 1);
        Rl = R + 1e-6 * trace(R)/N * eye(N);          % diagonal loading
        P  = 1 ./ real(sum(conj(A) .* (Rl \ A), 1));
    case 'music'
        [V, D]  = eig((R + R')/2);
        [~, ix] = sort(real(diag(D)), 'descend');
        En      = V(:, ix(L+1:end));                   % noise subspace
        P       = 1 ./ real(sum(abs(En' * A).^2, 1));
    otherwise
        error('doa_spectrum: unknown method "%s"', method);
end
end
