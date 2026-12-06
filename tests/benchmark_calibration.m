%% benchmark_calibration.m
% Time the published per-pixel calibration (opt_k_Revision_daily with the
% j1 settings) against the vectorised pipeline on synthetic data over the
% full calibration period (2002-11-01 to 2009-12-31). Prints per-pixel
% times and the agreement of k and J.

here = fileparts(mfilename('fullpath'));
run(fullfile(here, '..', 'smart_setup.m'));
addpath(here, fullfile(here, 'reference'));
cfg = smart_config();

nLegacy = 4;      % pixels for the (slow) published code
nNew    = 4096;   % pixels for the vectorised solver
S  = make_synthetic(nNew, datetime(2002,11,1), datetime(2009,12,31), 11);
ti = smart_time_index(S.DN_daily, S.DN_monthly);
P.daily = S.Pd; P.monthly = S.Pm;
Pc = S.Pclim(ti.monthOfDay, :); Lc = S.Lclim(ti.monthOfDay, :);
cols = 5:4 + nLegacy;   % skip the degenerate test pixels
legacyOpts = optimoptions('fmincon', 'Algorithm', 'active-set', 'Display', 'off');

fprintf('Daily calibration, T = %d days\n', numel(S.DN_daily));
fprintf('%-12s %14s %14s %14s %12s %12s\n', 'model', 'legacy s/px', 'fmincon s/px', ...
    'golden s/px', 'max|dk|', 'max(Jl-Jg)');
for f = 1:4
    model = smart_model_name(f, 'daily');
    X = smart_predictor('daily', model, ti, P, cfg);

    % published code
    kl = NaN(1, nLegacy); tic;
    for i = 1:nLegacy
        j = cols(i);
        kl(i) = ref_opt_k_daily(legacyOpts, S.Pd(:, j), S.Pm(:, j), S.Pclim(:, j), ...
            S.Ld(:, j), S.Lclim(:, j), S.DN_daily, S.DN_monthly, f);
    end
    tLegacy = toc/nLegacy;

    % new code, same solver
    c = cfg; c.solver = 'fmincon'; tic;
    kf = smart_calibrate(S.Ld(:, cols), X(:, cols), Pc(:, cols), Lc(:, cols), model, c);
    tFmincon = toc/nLegacy;

    % new code, vectorised golden section on all pixels
    c = cfg; c.solver = 'golden'; tic;
    [kg, ~, Jg] = smart_calibrate(S.Ld, X, Pc, Lc, model, c);
    tGolden = toc/nNew;

    Jl = abs(1 - smart_corr(S.Ld(:, cols), smart_lai_model(kl, X(:, cols), Pc(:, cols), Lc(:, cols), model))) ...
        + cfg.lambda*kl.^2;
    fprintf('%-12s %14.3g %14.3g %14.3g %12.2e %12.2e   (k legacy vs fmincon-new: %.1e)\n', model, ...
        tLegacy, tFmincon, tGolden, max(abs(kg(cols) - kl)), max(Jl - Jg(cols)), max(abs(kf - kl)));
end
