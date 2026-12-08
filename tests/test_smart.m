function tests = test_smart
%TEST_SMART Equivalence of the vectorised pipeline with the published code.
%   Run from MATLAB:  results = runtests('tests/test_smart.m')
%   The reference implementations in tests/reference are verbatim copies of
%   the published per-pixel code (opt_k_Revision_*.m, h2/j2 loops).
tests = functiontests(localfunctions);
end

%% Fixtures ---------------------------------------------------------------
function setupOnce(tc)
here = fileparts(mfilename('fullpath'));
run(fullfile(here, '..', 'smart_setup.m'));
addpath(here, fullfile(here, 'reference'));
cfg = smart_config();
cfg.useParallel = false;
tc.TestData.cfg = cfg;
tc.TestData.S = make_synthetic(40, datetime(2002,11,1), datetime(2004,12,31), 7);
tc.TestData.ti = smart_time_index(tc.TestData.S.DN_daily, tc.TestData.S.DN_monthly);
tc.TestData.hasOptim = has_toolbox('fmincon', 'Optimization_Toolbox');
tc.TestData.hasStats = has_toolbox('corr', 'Statistics_Toolbox');
tc.TestData.hasMap   = has_toolbox('geotiffwrite', 'MAP_Toolbox');
if tc.TestData.hasOptim
    tc.TestData.legacyOpts = optimoptions('fmincon', 'Algorithm', 'active-set', 'Display', 'off');
end
end

%% Building blocks --------------------------------------------------------
function test_corr_matches_statistics_toolbox(tc)
assumeTrue(tc, tc.TestData.hasStats, 'Statistics and Machine Learning Toolbox not available');
rng(1);
A = randn(300, 50); B = A + randn(300, 50);
A(rand(size(A)) < 0.2) = NaN; B(rand(size(B)) < 0.2) = NaN;
B(:, 7) = 3;                 % constant
A(:, 9) = NaN; A(5, 9) = 1;  % one value
[r, n] = smart_corr(A, B);
for j = 1:50
    rr = corr(A(:, j), B(:, j), 'rows', 'pairwise');
    if isnan(rr)
        verifyTrue(tc, isnan(r(j)));
    else
        verifyEqual(tc, r(j), rr, 'AbsTol', 1e-12);
    end
    verifyEqual(tc, n(j), sum(~isnan(A(:, j)) & ~isnan(B(:, j))));
end
end

function test_model_name_mapping(tc)
for ts = {'daily', 'monthly'}
    for f = 0:4
        verifyEqual(tc, smart_model_name(smart_model_name(f, ts{1}), ts{1}), f);
    end
end
verifyEqual(tc, smart_model_name(2, 'monthly'), 'linear');
verifyEqual(tc, smart_model_name(2, 'daily'), 'logistic');
end

function test_encode_saturation(tc)
cfg = tc.TestData.cfg;
V = [1.5; 40; NaN; 120];
verifyWarning(tc, @() smart_encode(V, 'int16', cfg), 'smart:saturation');
E16 = smart_encode(V, 'int16', cfg);
verifyEqual(tc, double(E16(2))/cfg.scaleFactor, 32.767);  % published storage
E32 = smart_encode(V, 'int32', cfg);
verifyEqual(tc, double(E32([1 2 4]))/cfg.scaleFactor, V([1 2 4]));
verifyEqual(tc, double(E32(3)), cfg.fillValue);
end

%% LAI model vs published h2/j2 loops --------------------------------------
function test_lai_hat_monthly_matches_h2(tc)
S = tc.TestData.S; ti = tc.TestData.ti; cfg = tc.TestData.cfg;
cfg.legacy.monthlyPowerAnnualMeanP = true;     % reproduce h2 exactly
cfg.monthlyZeroRainGuard = false;
k = 0.1 + 2.8*rand(1, size(S.Pm, 2));
for f = 0:4
    model = smart_model_name(f, 'monthly');
    X = smart_predictor('monthly', model, ti, S.Pm, cfg);
    Pc = S.Pclim(ti.monthOfMonth, :);
    if f == 1; Pc = repmat(mean(S.Pclim, 1, 'omitnan'), size(X, 1), 1); end
    Lnew = smart_lai_model(k, X, Pc, S.Lclim(ti.monthOfMonth, :), model);
    for j = 1:size(S.Pm, 2)
        Lref = ref_lai_hat_monthly(S.Pm(:, j), S.Pclim(:, j), S.Lclim(:, j), S.DN_monthly, f, k(j));
        verify_vec(tc, Lnew(:, j), Lref, 1e-12, sprintf('fType %d pixel %d', f, j));
    end
end
end

function test_lai_hat_daily_matches_j2(tc)
S = tc.TestData.S; ti = tc.TestData.ti; cfg = tc.TestData.cfg;
P.daily = S.Pd; P.monthly = S.Pm;
k = 0.1 + 2.8*rand(1, size(S.Pd, 2));
cols = 1:12;
for f = 0:4
    model = smart_model_name(f, 'daily');
    X = smart_predictor('daily', model, ti, P, cfg);
    Lnew = smart_lai_model(k, X, S.Pclim(ti.monthOfDay, :), S.Lclim(ti.monthOfDay, :), model);
    for j = cols
        Lref = ref_lai_hat_daily(S.Pd(:, j), S.Pm(:, j), S.Pclim(:, j), S.Lclim(:, j), ...
            S.DN_daily, S.DN_monthly, f, k(j));
        verify_vec(tc, Lnew(:, j), Lref, 1e-10, sprintf('fType %d pixel %d', f, j));
    end
end
end

%% Calibration vs published opt_k_Revision_* --------------------------------
function test_fmincon_matches_legacy_monthly(tc)
assumeTrue(tc, tc.TestData.hasOptim, 'Optimization Toolbox not available');
S = tc.TestData.S; ti = tc.TestData.ti; cfg = tc.TestData.cfg;
cfg.solver = 'fmincon';
cfg.monthlyZeroRainGuard = false;   % published monthly code
Pc = S.Pclim(ti.monthOfMonth, :); Lc = S.Lclim(ti.monthOfMonth, :);
Xr = smart_predictor('monthly', 'raw', ti, S.Pm, cfg);
Mr_new = smart_corr(S.Lm, smart_lai_model(1, Xr, Pc, Lc, 'raw'));
for f = 1:4
    model = smart_model_name(f, 'monthly');
    X = smart_predictor('monthly', model, ti, S.Pm, cfg);
    [k, R] = smart_calibrate(S.Lm, X, Pc, Lc, model, cfg);
    for j = 1:size(S.Pm, 2)
        % Skip ill-posed pixels: constant LAI (2), and power-model pixels with
        % a zero-rain month, where J jumps at k = 0 and the solution depends on
        % round-off in the last fmincon step (see CHANGES.md, item 8).
        if j == 2 || (strcmp(model, 'power') && any(S.Pm(:, j) == 0)); continue; end
        [kopt, Mo, Mr] = ref_opt_k_monthly(tc.TestData.legacyOpts, S.Pm(:, j), S.Pclim(:, j), ...
            S.Lm(:, j), S.Lclim(:, j), S.DN_monthly, f);
        verify_same(tc, [k(j) R(j) Mr_new(j)], [kopt Mo Mr], sprintf('monthly %s pixel %d', model, j));
    end
end
end

function test_fmincon_matches_legacy_daily(tc)
assumeTrue(tc, tc.TestData.hasOptim, 'Optimization Toolbox not available');
S = tc.TestData.S; ti = tc.TestData.ti; cfg = tc.TestData.cfg;
cfg.solver = 'fmincon';
P.daily = S.Pd; P.monthly = S.Pm;
Pc = S.Pclim(ti.monthOfDay, :); Lc = S.Lclim(ti.monthOfDay, :);
Xr = smart_predictor('daily', 'raw', ti, P, cfg);
Mr_new = smart_corr(S.Ld, smart_lai_model(1, Xr, Pc, Lc, 'raw'));
cols = 1:8;   % the published daily cost function is slow
for f = 1:4
    model = smart_model_name(f, 'daily');
    X = smart_predictor('daily', model, ti, P, cfg);
    [k, R] = smart_calibrate(S.Ld(:, cols), X(:, cols), Pc(:, cols), Lc(:, cols), model, cfg);
    for j = cols
        if j == 2; continue; end   % constant LAI: R is round-off noise
        [kopt, Mo, Mr] = ref_opt_k_daily(tc.TestData.legacyOpts, S.Pd(:, j), S.Pm(:, j), S.Pclim(:, j), ...
            S.Ld(:, j), S.Lclim(:, j), S.DN_daily, S.DN_monthly, f);
        verify_same(tc, [k(j) R(j) Mr_new(j)], [kopt Mo Mr], sprintf('daily %s pixel %d', model, j));
    end
end
end

function test_golden_not_worse_than_fmincon(tc)
assumeTrue(tc, tc.TestData.hasOptim, 'Optimization Toolbox not available');
S = tc.TestData.S; ti = tc.TestData.ti; cfg = tc.TestData.cfg;
P.daily = S.Pd; P.monthly = S.Pm;
cases = {'monthly', S.Lm, ti.monthOfMonth; 'daily', S.Ld, ti.monthOfDay};
for c = 1:2
    ts = cases{c, 1}; Y = cases{c, 2}; mo = cases{c, 3};
    Pin = P; if strcmp(ts, 'monthly'); Pin = S.Pm; end
    Pc = S.Pclim(mo, :); Lc = S.Lclim(mo, :);
    for model = {'power', 'linear', 'logistic', 'exponential'}
        X = smart_predictor(ts, model{1}, ti, Pin, cfg);
        cfg.solver = 'fmincon'; [kf, Rf, Jf] = smart_calibrate(Y, X, Pc, Lc, model{1}, cfg);
        cfg.solver = 'golden';  [kg, ~, Jg] = smart_calibrate(Y, X, Pc, Lc, model{1}, cfg);
        both = ~isnan(Jf) & ~isnan(Jg);
        both(2) = false;   % constant LAI: R is round-off noise
        % Both are local methods; J(k) is only piecewise smooth (clipping), so
        % either can stop slightly above the other. golden must not be worse
        % than fmincon by more than 1e-5 in J (observed: 1.9e-6 at most).
        verifyTrue(tc, all(Jg(both) <= Jf(both) + 1e-5), sprintf('%s %s', ts, model{1}));
        verifyTrue(tc, all(~isnan(kg) | isnan(Rf)), 'golden failed where R is defined');
        fprintf('  %-7s %-11s pixels=%d  max|dk|=%.2e  max(Jf-Jg)=%.2e  min(Jf-Jg)=%.2e\n', ts, model{1}, ...
            nnz(both), max(abs(kg(both) - kf(both))), max(Jf(both) - Jg(both)), min(Jf(both) - Jg(both)));
    end
end
end

%% Metrics vs published j3 loop --------------------------------------------
function test_metrics_match_j3(tc)
S = tc.TestData.S; ti = tc.TestData.ti; cfg = tc.TestData.cfg;
P.daily = S.Pd; P.monthly = S.Pm;
X = smart_predictor('daily', 'linear', ti, P, cfg);
H = smart_lai_model(0.3, X, S.Pclim(ti.monthOfDay, :), S.Lclim(ti.monthOfDay, :), 'linear');
T = size(H, 1);
toTensor = @(A) reshape(smart_encode(A.', 'int16', cfg), 5, 8, T);
obs = toTensor(S.Ld); hat = toTensor(H);
meanLAI = reshape(mean(S.Ld, 1, 'omitnan'), 5, 8);
M = smart_metrics_map(obs, hat, meanLAI, cfg);
for row = 1:5
    for col = 1:8
        if isnan(meanLAI(row, col)); continue; end
        a = double(squeeze(obs(row, col, :))); a(a == cfg.fillValue) = NaN; a = a/cfg.scaleFactor;
        b = double(squeeze(hat(row, col, :))); b(b == cfg.fillValue) = NaN; b = b/cfg.scaleFactor;
        verify_nan_equal(tc, M.R(row, col), pairwise_corrcoef(a, b), 1e-12);
        verify_nan_equal(tc, M.MSE(row, col), mean((a - b).^2, 'omitnan'), 1e-12);
        verifyEqual(tc, M.N(row, col), sum(~isnan(a) & ~isnan(b)));
    end
end
end

%% End-to-end through files -------------------------------------------------
function test_pipeline_end_to_end(tc)
assumeTrue(tc, tc.TestData.hasMap, 'Mapping Toolbox not available');
S = tc.TestData.S; cfg = tc.TestData.cfg;
cfg.dataDir = tempname; mkdir(cfg.dataDir); cleanup = onCleanup(@() rmdir(cfg.dataDir, 's'));
cfg.chunkSize = 7;   % several blocks
nr = 5; nc = 8;
T3 = @(A, cls) reshape(smart_encode(A.', cls, cfg), nr, nc, []);
C3 = @(A) reshape(A.', nr, nc, []);
P_daily = T3(S.Pd, 'int32'); DN_daily = S.DN_daily;            %#ok<NASGU>
P_monthly = T3(S.Pm, 'int32'); DN_monthly = S.DN_monthly;      %#ok<NASGU>
LAI_daily = T3(S.Ld, 'int16'); LAI_monthly = T3(S.Lm, 'int16'); %#ok<NASGU>
P_climate = C3(S.Pclim); LAI_climate = C3(S.Lclim);            %#ok<NASGU>
f = @(n) fullfile(cfg.dataDir, n);
save(f('P_daily_cal.mat'), 'P_daily', 'DN_daily'); save(f('P_monthly_cal.mat'), 'P_monthly', 'DN_monthly');
save(f('LAI_daily_cal.mat'), 'LAI_daily', 'DN_daily'); save(f('LAI_monthly_cal.mat'), 'LAI_monthly', 'DN_monthly');
save(f('P_climate_cal.mat'), 'P_climate'); save(f('LAI_climate_cal.mat'), 'LAI_climate');
R = georefcells([-30 -29.75], [140 140.4], [nr nc], 'ColumnsStartFrom', 'north');
meanLAI = reshape(mean(S.Ld, 1, 'omitnan'), nr, nc);
meanP = reshape(mean(S.Pd, 1, 'omitnan'), nr, nc); meanP(4) = 0;   % excluded pixel
LC = ones(nr, nc); LC(6) = 0;                                       % excluded pixel
geotiffwrite(f('LAI_mean_cal.tif'), single(meanLAI), R);
geotiffwrite(f('P_mean_cal.tif'), single(meanP), R);
geotiffwrite(f(cfg.lcFile), uint8(LC), R);

for ts = {'daily', 'monthly'}
    in = smart_load_inputs(cfg, 'cal', ts{1});
    res = smart_calibrate_map(in, {'power', 'linear'}, cfg);
    valid = ~isnan(meanLAI) & meanP ~= 0 & LC ~= 0;
    verifyTrue(tc, all(isnan(res(1).k(~valid))));

    % Same result as a single block on the decoded matrices
    ids = find(valid);
    blk = smart_block(in, ids, cfg, true);
    X = smart_predictor(ts{1}, 'linear', in.ti, blk.P, cfg);
    k = smart_calibrate(blk.Y, X, blk.Pc, blk.Lc, 'linear', cfg);
    verify_vec(tc, res(2).k(ids).', k, 0, 'block vs map');

    H = smart_predict_map(in, 'linear', res(2).k, cfg);
    verifyEqual(tc, size(H, 3), size(in.LAI_obs, 3));
    verifyTrue(tc, all(H(4, 1, :) == cfg.fillValue, 'all'));
    M = smart_metrics_map(in.LAI_obs, H, meanLAI, cfg);
    ok = ~isnan(res(2).Mopt(ids)) & ids ~= 2;   % pixel 2: constant LAI, R is round-off noise
    verifyEqual(tc, M.R(ids(ok)), res(2).Mopt(ids(ok)), 'AbsTol', 1e-3);  % LAI-hat quantised to 1e-3
end
end

%% Documented issue: monthly power model with a zero-rain month ------------
function test_power_zero_rain_discontinuity(tc)
S = tc.TestData.S; ti = tc.TestData.ti; cfg = tc.TestData.cfg;
j = find(any(S.Pm == 0, 1) & ~isnan(S.Lclim(1, :)), 1);
verifyNotEmpty(tc, j);
Pc = S.Pclim(ti.monthOfMonth, j); Lc = S.Lclim(ti.monthOfMonth, j);
cfg.monthlyZeroRainGuard = false;
X = smart_predictor('monthly', 'power', ti, S.Pm(:, j), cfg);
R0 = smart_corr(S.Lm(:, j), smart_lai_model(0, X, Pc, Lc, 'power'));
R1 = smart_corr(S.Lm(:, j), smart_lai_model(1e-9, X, Pc, Lc, 'power'));
verifyGreaterThan(tc, abs(R0 - R1), 1e-3);          % jump without the guard
cfg.monthlyZeroRainGuard = true;
X = smart_predictor('monthly', 'power', ti, S.Pm(:, j), cfg);
R0 = smart_corr(S.Lm(:, j), smart_lai_model(0, X, Pc, Lc, 'power'));
R1 = smart_corr(S.Lm(:, j), smart_lai_model(1e-9, X, Pc, Lc, 'power'));
verifyLessThan(tc, abs(R0 - R1), 1e-6);              % continuous with the guard
end

%% Helpers ------------------------------------------------------------------
function tf = has_toolbox(fn, feature)
tf = exist(fn, 'file') == 2 && license('test', feature);
end

function r = pairwise_corrcoef(a, b)
% Pearson correlation on rows where both are finite (base MATLAB corrcoef).
ok = ~isnan(a) & ~isnan(b);
if nnz(ok) < 2; r = NaN; return; end
C = corrcoef(a(ok), b(ok));
r = C(1, 2);
end

function verify_vec(tc, a, b, rtol, msg)
verifyEqual(tc, isnan(a), isnan(b), [msg ': NaN pattern']);
ok = ~isnan(a) & ~isnan(b);
verifyEqual(tc, a(ok), b(ok), 'RelTol', rtol, 'AbsTol', 1e-14, msg);
end

function verify_same(tc, new, ref, msg)
% new/ref = [k R Mraw]. The optimum must agree in J = |1-R| + 0.01k^2 to
% 1e-6, the fmincon function tolerance (k itself only to its step
% tolerance; round-off in R moves the stopping point); undefined R must
% be reproduced with the same k; Mraw to round-off.
lambda = 0.01;
if isnan(ref(2))
    verifyTrue(tc, isnan(new(2)), [msg ': R defined in new code only']);
    verifyEqual(tc, new(1), ref(1), 'AbsTol', 1e-6, [msg ': k (undefined R)']);
else
    Jn = abs(1 - new(2)) + lambda*new(1)^2;
    Jr = abs(1 - ref(2)) + lambda*ref(1)^2;
    verifyEqual(tc, Jn, Jr, 'AbsTol', 1e-6, sprintf('%s: J (k new %.6f, legacy %.6f)', msg, new(1), ref(1)));
end
verify_nan_equal(tc, new(3), ref(3), 1e-12, [msg ': Mraw']);
end

function verify_nan_equal(tc, a, b, tol, msg)
if nargin < 5; msg = ''; end
if isnan(b)
    verifyTrue(tc, isnan(a), msg);
else
    verifyEqual(tc, a, b, 'AbsTol', tol, msg);
end
end
