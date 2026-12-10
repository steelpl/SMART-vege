%% make_readme_figure.m
% Draws docs/smart_vege_overview.png, the overview figure at the top of the
% README, from the synthetic example (same data and steps as
% example_smart_lai.m). Base MATLAB only.
%
% a) One pixel (median validation R), 2010-2011: trailing 30-day mean
%    rainfall against the monthly rainfall climatology, anomalies shaded (top);
%    observed LAI, LAI climatology and the calibrated linear model (bottom).
% b) Validation R (2010-2014) of all pixels for the LAI climatology alone,
%    the raw model (k = 1) and the calibrated linear model.

root = fileparts(fileparts(mfilename('fullpath')));
if isempty(root); root = fileparts(pwd); end
addpath(root, fullfile(root, 'config'), fullfile(root, 'src'), fullfile(root, 'tests'));
cfg = smart_config();

%% Data and calibration (as in example_smart_lai.m)
nPix = 200;
S  = make_synthetic(nPix, datetime(2002, 11, 1), datetime(2014, 12, 31), 1);
ti = smart_time_index(S.DN_daily, S.DN_monthly);
cal = S.DN_daily <= datenum(2009, 12, 31);
val = ~cal;
P.daily = S.Pd; P.monthly = S.Pm;
mon = ti.monthOfDay;
[Pc, Lc] = deal(NaN(size(S.Pd)));
for per = {cal, val}
    in = per{1};
    for m = 1:12
        rows = in & mon == m;
        Pc(rows, :) = repmat(mean(S.Pd(rows, :), 1, 'omitnan'), nnz(rows), 1);
        Lc(rows, :) = repmat(mean(S.Ld(rows, :), 1, 'omitnan'), nnz(rows), 1);
    end
end

X = smart_predictor('daily', 'linear', ti, P, cfg);      % 30-day mean rainfall
k = smart_calibrate(S.Ld(cal, :), X(cal, :), Pc(cal, :), Lc(cal, :), 'linear', cfg);
Lhat = smart_lai_model(k, X, Pc, Lc, 'linear');
Xr = smart_predictor('daily', 'raw', ti, P, cfg);
Lraw = smart_lai_model(1, Xr, Pc, Lc, 'raw');

Rclim = smart_corr(S.Ld(val, :), Lc(val, :));
Rraw  = smart_corr(S.Ld(val, :), Lraw(val, :));
Rlin  = smart_corr(S.Ld(val, :), Lhat(val, :));
ok = ~isnan(Rclim) & ~isnan(Rraw) & ~isnan(Rlin);
ok(1:4) = false;                       % test pixels of make_synthetic (no LAI, constant, ...)
med = [median(Rclim(ok)), median(Rraw(ok)), median(Rlin(ok))];
fprintf('pixels: %d; median validation R: climatology %.3f, raw %.3f, calibrated linear %.3f\n', ...
    nnz(ok), med);

% example pixel: validation R closest to the median of the calibrated model
cand = find(ok);
[~, i] = min(abs(Rlin(cand) - med(3)));
j = cand(i);
fprintf('example pixel %d: k = %.2f, R = %.3f\n', j, k(j), Rlin(j));

%% Figure
cWet   = [0.40 0.62 0.85];             % wetter than climatology
cDry   = [0.80 0.60 0.35];             % drier than climatology
cRain30 = [0.13 0.35 0.62];            % 30-day mean rainfall
cNorm  = [0.30 0.30 0.30];             % climatology (rainfall and LAI)
cObs   = [0.55 0.55 0.55];             % observed LAI
cModel = [0.00 0.53 0.27];             % calibrated model (focal)
fs = [11 10 9];                        % base, annotation/legend, ticks

w = S.DN_daily >= datenum(2010, 1, 1) & S.DN_daily < datenum(2012, 1, 1);

fig = figure('Units', 'inches', 'Position', [1 1 7.6 3.9], 'Color', 'w');
tl = tiledlayout(fig, 3, 3, 'TileSpacing', 'compact', 'Padding', 'compact');

% a, top: 30-day rainfall against its climatology (numeric x in days)
t = S.DN_daily(w);
r30 = X(w, j); rc = Pc(w, j);
ax1 = nexttile(tl, 1, [1 2]);
hold(ax1, 'on');
hWet = fill(ax1, [t; flipud(t)], [max(r30, rc); flipud(rc)], cWet, ...
    'EdgeColor', 'none', 'FaceAlpha', 0.45);
hDry = fill(ax1, [t; flipud(t)], [min(r30, rc); flipud(rc)], cDry, ...
    'EdgeColor', 'none', 'FaceAlpha', 0.45);
h30 = plot(ax1, t, r30, '-', 'Color', cRain30, 'LineWidth', 1.4);
hPc = plot(ax1, t, rc, '--', 'Color', cNorm, 'LineWidth', 1.0);
ylabel(ax1, {'Rainfall,', '30-day (mm/d)'});
title(ax1, 'a  Rainfall anomalies move LAI above or below its climatology', ...
    'FontWeight', 'normal', 'FontSize', fs(1));
legend(ax1, [h30 hPc hWet hDry], {'30-day mean', 'climatology', 'wetter', 'drier'}, ...
    'Location', 'northwest', 'NumColumns', 4, 'Box', 'off', 'FontSize', fs(2));
ylim(ax1, [0 max([r30; rc]) * 1.55]);

% a, bottom: LAI
ax2 = nexttile(tl, 4, [2 2]);
hObs = plot(ax2, t, S.Ld(w, j), '.', 'Color', cObs, 'MarkerSize', 5);
hold(ax2, 'on');
hLc = plot(ax2, t, Lc(w, j), '--', 'Color', cNorm, 'LineWidth', 1.0);
hMod = plot(ax2, t, Lhat(w, j), '-', 'Color', cModel, 'LineWidth', 1.6);
ylabel(ax2, 'LAI (m^2/m^2)');
legend(ax2, [hObs hLc hMod], {'observed', 'climatology', 'SMART-vege'}, ...
    'Location', 'northwest', 'Box', 'off', 'FontSize', fs(2), 'NumColumns', 3);
yl = [min(S.Ld(w, j)) max(S.Ld(w, j))];
ylim(ax2, yl + [-0.05 0.30] * diff(yl));
linkaxes([ax1 ax2], 'x');
xlim(ax2, [t(1) t(end)]);
tk = datenum([2010 2010 2011 2011 2012], [1 7 1 7 1], 1);
set([ax1 ax2], 'XTick', tk);
ax1.XTickLabel = [];
ax2.XTickLabel = cellstr(datestr(tk, 'mmm yyyy'));

% b: validation R across pixels
ax3 = nexttile(tl, 3, [3 1]);
names = {'climatology', 'raw (k = 1)', 'calibrated'};
cols = {cNorm, cObs, cModel};
R = {Rclim(ok), Rraw(ok), Rlin(ok)};
hold(ax3, 'on');
for g = 1:3
    boxchart(ax3, g*ones(nnz(ok), 1), R{g}(:), 'BoxFaceColor', cols{g}, ...
        'MarkerColor', cols{g}, 'MarkerStyle', '.', 'BoxWidth', 0.5);
    text(ax3, g + 0.33, med(g), sprintf('%.2f', med(g)), 'HorizontalAlignment', 'left', ...
        'VerticalAlignment', 'middle', 'FontSize', fs(2), 'Color', cols{g});
end
xlim(ax3, [0.5 3.75]);
xticks(ax3, 1:3);
xticklabels(ax3, names);
xtickangle(ax3, 30);
ylabel(ax3, 'R with observed LAI, 2010-2014');
title(ax3, 'b  The rainfall term raises R', ...
    'FontWeight', 'normal', 'FontSize', fs(1));
text(ax3, 0.6, 0.04, sprintf('n = %d pixels, median labelled', nnz(ok)), ...
    'FontSize', fs(2), 'Color', cNorm, 'VerticalAlignment', 'bottom');
ylim(ax3, [0 1]);

for ax = [ax1 ax2 ax3]
    ax.FontSize = fs(3);
    ax.XLabel.FontSize = fs(1); ax.YLabel.FontSize = fs(1);
    ax.TickDir = 'out'; ax.Box = 'off';
    ax.TitleHorizontalAlignment = 'left';
end
ax1.Title.FontSize = fs(1); ax3.Title.FontSize = fs(1);

out = fullfile(root, 'docs', 'smart_vege_overview.png');
exportgraphics(fig, out, 'Resolution', 200);
fprintf('saved %s\n', out);
