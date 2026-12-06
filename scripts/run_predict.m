%% run_predict.m
% Produce LAI-hat tensors with k calibrated on calPeriod (replaces
% h2_cal_LAIhat_Revision_monthly and j2_cal_LAIhat_Revision_daily).
%
% Output: <cfg.outDir>/LAI_<timescale>_hat_<period><fType>.mat with the
%         published variable names (LAI_daily_hat or LAI_monthly_hat, DN_*),
%         fType following smart_model_name (0 = raw).

if exist('smart_config', 'file') ~= 2
    run(fullfile(fileparts(mfilename('fullpath')), '..', 'smart_setup.m'));
end
cfg = smart_config();

period    = 'val';
calPeriod = 'cal';
timescale = 'daily';
models    = [{'raw'}, cfg.models];

if ~exist(cfg.outDir, 'dir'); mkdir(cfg.outDir); end
in = smart_load_inputs(cfg, period, timescale, false);

for m = 1:numel(models)
    model = models{m};
    if strcmp(model, 'raw')
        kmap = [];
    else
        S = load(fullfile(cfg.outDir, sprintf('k_%s_%s_%s.mat', timescale, model, calPeriod)), 'k');
        kmap = S.k;
    end
    out.(sprintf('LAI_%s_hat', timescale)) = smart_predict_map(in, model, kmap, cfg);
    if strcmp(timescale, 'daily'); out.DN_daily = in.DN_daily; else; out.DN_monthly = in.DN_monthly; end
    out.model = model;

    fType = smart_model_name(model, timescale);
    fn = fullfile(cfg.outDir, sprintf('LAI_%s_hat_%s%d.mat', timescale, period, fType));
    save(fn, '-struct', 'out', '-v7.3');
    fprintf('%s written (%s)\n', fn, model);
    clear out
end
