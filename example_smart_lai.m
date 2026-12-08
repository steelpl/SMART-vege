%% example_smart_lai.m
% Worked example of the SMART LAI parameterisation on synthetic data.
%
% Runs in base MATLAB (no toolbox), including MATLAB Online basic, in about
% ten seconds. The real pipeline (scripts/run_*.m) needs MODIS LAI, AWAP
% rainfall and the Mapping Toolbox, which are not part of this repository;
% this example uses tests/make_synthetic.m instead, which generates daily
% rainfall and LAI with the same structure (seasonal cycle, rain-driven LAI
% anomalies, gaps).
%
% Steps, as in the published daily analysis (Kim, Ajami and Sharma 2020):
%   1. climatology of rainfall and LAI per calendar month, per period
%   2. calibrate k for every pixel and model on 2002-11 to 2009-12
%   3. apply k to 2010-2014 and compare with the observed LAI
%
% Output: a table in the Command Window and outputs/example_smart_lai.png

close all;
root = fileparts(mfilename('fullpath'));
if isempty(root); root = pwd; end
addpath(root, fullfile(root, 'config'), fullfile(root, 'src'), fullfile(root, 'tests'));
cfg = smart_config();                 % default solver: 'golden' (base MATLAB)

%% 1. Synthetic data: 200 pixels, daily, 2002-11-01 to 2014-12-31
nPix = 200;
S  = make_synthetic(nPix, datetime(2002, 11, 1), datetime(2014, 12, 31), 1);
ti = smart_time_index(S.DN_daily, S.DN_monthly);
cal = S.DN_daily <= datenum(2009, 12, 31);
val = ~cal;
P.daily = S.Pd;
P.monthly = S.Pm;

% Climatology per calendar month, computed within each period
month = ti.monthOfDay;
[Pc, Lc] = deal(NaN(size(S.Pd)));
for per = {cal, val}
    in = per{1};
    for m = 1:12
        rows = in & month == m;
        Pc(rows, :) = repmat(mean(S.Pd(rows, :), 1, 'omitnan'), nnz(rows), 1);
        Lc(rows, :) = repmat(mean(S.Ld(rows, :), 1, 'omitnan'), nnz(rows), 1);
    end
end

%% 2-3. Calibrate on 2002-2009, validate on 2010-2014
models = [{'raw'}, cfg.models];       % raw = power model with k = 1
nM = numel(models);
[k, Rcal, Rval] = deal(NaN(nM, nPix));
Lhat = cell(1, nM);
tic;
for i = 1:nM
    X = smart_predictor('daily', models{i}, ti, P, cfg);
    if strcmp(models{i}, 'raw')
        k(i, :) = 1;
    else
        k(i, :) = smart_calibrate(S.Ld(cal, :), X(cal, :), Pc(cal, :), Lc(cal, :), models{i}, cfg);
    end
    Lhat{i} = smart_lai_model(k(i, :), X, Pc, Lc, models{i});
    Rcal(i, :) = smart_corr(S.Ld(cal, :), Lhat{i}(cal, :));
    Rval(i, :) = smart_corr(S.Ld(val, :), Lhat{i}(val, :));
end
tRun = toc;

fprintf('\nSMART LAI parameterisation, synthetic example (%d pixels, %d days)\n', ...
    nPix, numel(S.DN_daily));
fprintf('%-12s %10s %16s %16s\n', 'model', 'median k', 'median R (cal)', 'median R (val)');
for i = 1:nM
    fprintf('%-12s %10.3f %16.3f %16.3f\n', models{i}, median(k(i, :), 'omitnan'), ...
        median(Rcal(i, :), 'omitnan'), median(Rval(i, :), 'omitnan'));
end
fprintf('Calibration and prediction: %.1f s\n', tRun);

%% Figure
[~, best] = max(median(Rval, 2, 'omitnan'));
j = 10;                                % example pixel
d = datetime(S.DN_daily, 'ConvertFrom', 'datenum');
w = val & d < datetime(2012, 1, 1);    % two validation years

fig = figure('Color', 'w', 'Position', [100 100 1000 650]);
tl = tiledlayout(fig, 2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

ax = nexttile(tl, [1 2]);
plot(ax, d(w), S.Ld(w, j), '.', 'Color', [0.6 0.6 0.6], 'DisplayName', 'observed LAI');
hold(ax, 'on');
plot(ax, d(w), Lc(w, j), '-', 'Color', [0.2 0.2 0.2], 'DisplayName', 'climatology');
plot(ax, d(w), Lhat{1}(w, j), '-', 'Color', [0.85 0.33 0.10], 'DisplayName', 'raw (k = 1)');
plot(ax, d(w), Lhat{best}(w, j), '-', 'Color', [0 0.45 0.74], 'LineWidth', 1.2, ...
    'DisplayName', sprintf('%s (k = %.2f)', models{best}, k(best, j)));
ylabel(ax, 'LAI (m^2 m^{-2})');
title(ax, sprintf('Pixel %d, validation period', j));
legend(ax, 'Location', 'northwest', 'NumColumns', 2);
grid(ax, 'on');

ax = nexttile(tl);
bar(ax, categorical(models, models), median(Rval, 2, 'omitnan'), 'FaceColor', [0 0.45 0.74]);
ylabel(ax, 'Median R, validation');
ylim(ax, [0 1]);
title(ax, 'Correlation with observed LAI');
grid(ax, 'on');

ax = nexttile(tl);
histogram(ax, k(best, :), 0:0.1:3, 'FaceColor', [0 0.45 0.74]);
xlabel(ax, sprintf('Calibrated k (%s model)', models{best}));
ylabel(ax, 'Number of pixels');
title(ax, 'Calibrated parameter');
grid(ax, 'on');

outDir = fullfile(root, 'outputs');
if ~exist(outDir, 'dir'); mkdir(outDir); end
exportgraphics(fig, fullfile(outDir, 'example_smart_lai.png'), 'Resolution', 150);
fprintf('Figure saved to %s\n', fullfile(outDir, 'example_smart_lai.png'));
