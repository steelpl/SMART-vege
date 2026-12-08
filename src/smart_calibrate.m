function [k, R, J] = smart_calibrate(Y, X, Pc, Lc, model, cfg)
%SMART_CALIBRATE Calibrate k for every pixel (column) of a block.
%   [k, R, J] = smart_calibrate(Y, X, Pc, Lc, model, cfg)
%
%   Y      : T x n observed LAI
%   X      : T x n rainfall predictor (smart_predictor)
%   Pc, Lc : T x n rainfall and LAI climatology of each time step
%   model  : 'power' | 'linear' | 'logistic' | 'exponential'
%   cfg    : smart_config (solver, kBounds, k0, lambda, gridStep, tolK,
%            useParallel)
%
%   Minimises J(k) = |1 - R(k)| + lambda*k^2 on cfg.kBounds, where R is the
%   Pearson correlation between observed and modelled LAI (pairwise NaN
%   removal). Returns k, R at k, and J at k (1 x n each). k = NaN where the
%   pixel cannot be calibrated.
%
%   Solvers (cfg.solver)
%   'golden'  Grid scan at cfg.gridStep, then golden-section refinement in
%             the bracket around the best grid point. All pixels of the block
%             are processed together, one model evaluation per step.
%   'fminbnd' Per-pixel fminbnd on the same bounds.
%   'fmincon' Per-pixel fmincon (active-set, x0 = cfg.k0) with the published
%             cost function, including its handling of an undefined R
%             (J = lambda*k^2, so such pixels return k = 0, R = NaN).
%
%   With 'golden' and 'fminbnd', an undefined R is treated as J = Inf and a
%   pixel without any defined R returns k = NaN.

n = size(Y, 2);
lb = cfg.kBounds(1); ub = cfg.kBounds(2);

switch lower(cfg.solver)
    case 'golden'
        k = golden_block(Y, X, Pc, Lc, model, cfg);

    case {'fminbnd', 'fmincon'}
        k = NaN(1, n);
        method = lower(cfg.solver);
        if strcmp(method, 'fmincon') && ~(exist('fmincon', 'file') == 2 ...
                && license('test', 'Optimization_Toolbox'))
            error('smart:noOptimToolbox', ['cfg.solver = ''fmincon'' (reproduction of ', ...
                'the published optimiser) needs the Optimization Toolbox. ', ...
                'Use the default ''golden'' or ''fminbnd'', which need no toolbox.']);
        end
        if cfg.useParallel
            parfor j = 1:n
                k(j) = solve_pixel(method, Y(:,j), X(:,j), Pc(:,j), Lc(:,j), model, cfg);
            end
        else
            for j = 1:n
                k(j) = solve_pixel(method, Y(:,j), X(:,j), Pc(:,j), Lc(:,j), model, cfg);
            end
        end

    otherwise
        error('smart:solver', 'Unknown solver "%s".', cfg.solver);
end

k(k < lb | k > ub) = min(max(k(k < lb | k > ub), lb), ub);
R = smart_corr(Y, smart_lai_model(k, X, Pc, Lc, model));
R(isnan(k)) = NaN;
J = abs(1 - R) + cfg.lambda*k.^2;
end

%% ------------------------------------------------------------------------
function k = golden_block(Y, X, Pc, Lc, model, cfg)
lb = cfg.kBounds(1); ub = cfg.kBounds(2); tol = cfg.tolK;
f = @(kk) objective(kk, Y, X, Pc, Lc, model, cfg.lambda);

% 1) grid scan
grid = unique([lb:cfg.gridStep:ub, ub]);
G = numel(grid);
Jg = Inf(G, size(Y, 2));
for g = 1:G
    Jg(g, :) = f(grid(g));
end
[Jbest, ib] = min(Jg, [], 1);
k = grid(ib);
ok = isfinite(Jbest);
k(~ok) = NaN;
if ~any(ok); return; end

% 2) golden-section refinement in [grid(ib-1), grid(ib+1)]
a = grid(max(ib - 1, 1));
b = grid(min(ib + 1, G));
gr = (sqrt(5) - 1)/2;
c = b - gr*(b - a);
d = a + gr*(b - a);
fc = f(c);
fd = f(d);
nIter = max(0, ceil(log(tol/max(b - a))/log(gr)));
for it = 1:nIter
    m = fc < fd;                         % minimum lies in [a, d]
    b(m) = d(m);   d(m) = c(m);   fd(m) = fc(m);
    a(~m) = c(~m); c(~m) = d(~m); fc(~m) = fd(~m);
    c(m)  = b(m)  - gr*(b(m)  - a(m));
    d(~m) = a(~m) + gr*(b(~m) - a(~m));
    knew = c; knew(~m) = d(~m);
    fnew = f(knew);
    fc(m) = fnew(m); fd(~m) = fnew(~m);
end
kg = (a + b)/2;
fg = f(kg);
better = ok & fg <= Jbest;
k(better) = kg(better);
end

function J = objective(k, Y, X, Pc, Lc, model, lambda)
r = smart_corr(Y, smart_lai_model(k, X, Pc, Lc, model));
J = abs(1 - r) + lambda*k.^2;
J(isnan(J)) = Inf;
end

%% ------------------------------------------------------------------------
function k = solve_pixel(method, y, x, pc, lc, model, cfg)
lb = cfg.kBounds(1); ub = cfg.kBounds(2);
switch method
    case 'fminbnd'
        fun = @(kk) objective(kk, y, x, pc, lc, model, cfg.lambda);
        if ~isfinite(fun(cfg.k0)); k = NaN; return; end
        k = fminbnd(fun, lb, ub, optimset('TolX', cfg.tolK, 'Display', 'off'));
        if ~isfinite(fun(k)); k = NaN; end

    case 'fmincon'
        opts = optimoptions('fmincon', 'Algorithm', 'active-set', 'Display', 'off');
        try
            k = fmincon(@(kk) legacy_objective(kk, y, x, pc, lc, model, cfg.lambda), ...
                cfg.k0, [], [], [], [], lb, ub, [], opts);
        catch
            k = NaN;
        end
end
end

function J = legacy_objective(k, y, x, pc, lc, model, lambda)
% Same value as fun_cost in opt_k_Revision_*.m. There, J = pdist([1, R]')
% with NaN rows removed; when R is NaN the row vector [1, NaN] is deleted
% entirely, pdist of the remaining 2 x 0 matrix returns 0, and J reduces to
% lambda*k^2 (the best attainable value), so fmincon drives k to 0.
r = smart_corr(y, smart_lai_model(k, x, pc, lc, model));
if isnan(r)
    J = lambda*sum(k.^2);
else
    J = abs(1 - r) + lambda*sum(k.^2);
end
end
