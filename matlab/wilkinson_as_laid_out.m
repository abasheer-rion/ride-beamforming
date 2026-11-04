%% The 4 into 1 combiner as laid out on board B
%
% The schematic combiner (wilkinson_combiner.m) has 10 mm links and the 100 ohm
% resistors right on the arm ends. On the board the four rows sit 21.5 mm apart,
% so each link is the 10 mm TLINE plus 10.96 mm more of 50 ohm line, and the arm
% ends are 5 mm apart with the 0402 resistor joined by two 2.02 mm, 0.5 mm wide
% traces. We model that here and try a few other ways to lay it out.
%
% Output:  experiments/wilkinson-as-laid-out.csv

clear; close all;
here = fileparts(mfilename('fullpath'));
repo = fileparts(here);
er = 4.4;  tand = 0.02;  h = 1.6e-3;  t_cu = 35e-6;  sigma_cu = 5.8e7;
f0 = 5.8e9;  band = [5.725e9 5.875e9];
f  = linspace(5.6e9, 6.0e9, 41);  inb = f >= band(1) & f <= band(2);

ms = @(w, L) txlineMicrostrip('Width', w, 'Height', h, 'Thickness', t_cu, 'EpsilonR', er, ...
                              'LossTangent', tand, 'SigmaCond', sigma_cu, 'LineLength', L);
w50 = 3.26e-3;  w707 = 1.67e-3;  Lq = 6.74e-3;

%           name                                          link (mm)  resistor trace (mm)  trace width (mm)
cases = {'schematic: 10 mm link, resistor on the arm ends',   10.00,  0,     0.5
         'as laid out: 20.96 mm link, 5 mm arm ends',          20.96,  2.02,  0.5
         'arm ends 3 mm apart (1.02 mm traces)',               20.96,  1.02,  0.5
         'arm ends 5 mm apart, 1.0 mm wide traces',            20.96,  2.02,  1.0
         'link 15 mm, 5 mm arm ends',                          15.00,  2.02,  0.5
         'bent arms, ends 2.6 mm apart, 0.3 mm traces',         20.96,  0.30,  0.5
         'bent arms, 0.3 mm traces, 15 mm link',                15.00,  0.30,  0.5
         'bent arms, 0.3 mm traces, 25 mm link',                25.00,  0.30,  0.5};
rows = {};
for k = 1:size(cases, 1)
    [L_link, L_r, w_r] = cases{k, 2:4};
    c = circuit('combiner');
    wilk(c, 1, 11, 12, ms, w707, Lq, L_r * 1e-3, w_r * 1e-3, 100);
    add(c, [11 21 0 0], ms(w50, L_link * 1e-3));
    add(c, [12 22 0 0], ms(w50, L_link * 1e-3));
    wilk(c, 21, 2, 3, ms, w707, Lq, L_r * 1e-3, w_r * 1e-3, 200);
    wilk(c, 22, 4, 5, ms, w707, Lq, L_r * 1e-3, w_r * 1e-3, 300);
    setports(c, [1 0], [2 0], [3 0], [4 0], [5 0]);
    sp = sparameters(c, f);
    [~, i0] = min(abs(f - f0));
    thru = arrayfun(@(p) -20*log10(abs(sp.Parameters(1, p, i0))), 2:5);
    ph   = arrayfun(@(p) rad2deg(angle(sp.Parameters(1, p, i0))), 2:5);
    iso = inf;
    for a = 2:5
        for b = a+1:5
            iso = min(iso, -max(20*log10(abs(squeeze(rfparam(sp, a, b))))));
        end
    end
    db_inb = @(x) max(20*log10(abs(x(inb))));
    rl_in  = max(arrayfun(@(p) db_inb(squeeze(rfparam(sp, p, p))), 2:5));
    rl_out = db_inb(squeeze(rfparam(sp, 1, 1)));
    rows(end+1, :) = {cases{k, 1}, L_link, L_r, w_r, mean(thru) - 10*log10(4), max(thru) - min(thru), ...
                      max(ph) - min(ph), iso, rl_in, rl_out}; %#ok<SAGROW>
end
T = cell2table(rows, 'VariableNames', {'layout', 'link_mm', 'resistor_trace_mm', 'trace_width_mm', ...
    'excess_loss_db', 'loss_spread_db', 'phase_spread_deg', 'worst_isolation_db', ...
    'worst_input_s11_db', 'worst_output_s11_db'});
writetable(T, fullfile(repo, 'experiments', 'wilkinson-as-laid-out.csv'));
disp(T(:, [1 5:10]));

function wilk(c, n_common, n_a, n_b, ms, w707, Lq, L_r, w_r, base)
% Two 70.7 ohm quarter wave arms; 100 ohm between the arm ends, on two short traces if L_r > 0
add(c, [n_common n_a 0 0], ms(w707, Lq));
add(c, [n_common n_b 0 0], ms(w707, Lq));
if L_r > 0
    add(c, [n_a base+1 0 0], ms(w_r, L_r));
    add(c, [base+2 n_b 0 0], ms(w_r, L_r));
    add(c, [base+1 base+2], resistor(100));
else
    add(c, [n_a n_b], resistor(100));
end
end
