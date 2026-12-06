%% run_metrics.m
% R, MSE and N between observed and modelled LAI (replaces
% h3_cal_Metric_Revision_monthly and j3_cal_Metric_Revision_daily).
%
% Outputs: <cfg.outDir>/LAI_<timescale>_Metric_<period><fType>.mat with the
%          published variable names (R<fType>, MSE<fType>, N<fType>), and
%          metrics_<timescale>_<period>.mat with all models.

if exist('smart_config', 'file') ~= 2
    run(fullfile(fileparts(mfilename('fullpath')), '..', 'smart_setup.m'));
end
cfg = smart_config();

period    = 'val';
timescale = 'daily';
fTypes    = 0:4;

S = load(fullfile(cfg.dataDir, sprintf('LAI_%s_%s.mat', timescale, period)));
LAIobs = S.(sprintf('LAI_%s', timescale));
meanLAI = readgeoraster(fullfile(cfg.dataDir, sprintf('LAI_mean_%s.tif', period)));

metrics = struct();
for f = fTypes
    model = smart_model_name(f, timescale);
    H = load(fullfile(cfg.outDir, sprintf('LAI_%s_hat_%s%d.mat', timescale, period, f)));
    M = smart_metrics_map(LAIobs, H.(sprintf('LAI_%s_hat', timescale)), meanLAI, cfg);
    metrics.(model) = M;

    L = struct();
    L.(sprintf('R%d', f)) = M.R; L.(sprintf('MSE%d', f)) = M.MSE; L.(sprintf('N%d', f)) = M.N;
    save(fullfile(cfg.outDir, sprintf('LAI_%s_Metric_%s%d.mat', timescale, period, f)), '-struct', 'L');
    fprintf('%-12s median R = %.3f, median MSE = %.3f\n', model, ...
        median(M.R(:), 'omitnan'), median(M.MSE(:), 'omitnan'));
end
save(fullfile(cfg.outDir, sprintf('metrics_%s_%s.mat', timescale, period)), 'metrics');
