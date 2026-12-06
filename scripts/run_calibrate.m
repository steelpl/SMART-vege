%% run_calibrate.m
% Calibrate k for every valid pixel and model (replaces h1_opt_k_Rrevision_monthly,
% j1_opt_k_Rrevision_daily and j1_opt_k_Rrevision_daily_Raijin).
%
% Inputs : <cfg.dataDir>/P_*_<period>.mat, LAI_*_<period>.mat, *_climate_<period>.mat,
%          LAI_mean_<period>.tif, P_mean_<period>.tif, MODIS_LC_2012.tif
% Outputs: <cfg.outDir>/k_<timescale>_<model>_<period>.mat (k, Mopt, Mraw, J, ...)
%          and, with cfg.writeLegacyFiles, beta_opt_results_hrs_WRR_<fType>[_daily].mat

if exist('smart_config', 'file') ~= 2
    run(fullfile(fileparts(mfilename('fullpath')), '..', 'smart_setup.m'));
end
cfg = smart_config();

period    = 'cal';        % 'cal' | 'val' | 'all'
timescale = 'daily';      % 'daily' | 'monthly'
models    = cfg.models;   % {'power','logistic','exponential','linear'}

if ~exist(cfg.outDir, 'dir'); mkdir(cfg.outDir); end
in  = smart_load_inputs(cfg, period, timescale);
res = smart_calibrate_map(in, models, cfg);

for m = 1:numel(res)
    S = res(m);
    S.cfg = cfg;
    save(fullfile(cfg.outDir, sprintf('k_%s_%s_%s.mat', timescale, S.model, period)), '-struct', 'S');

    if cfg.writeLegacyFiles
        k = S.k; Mopt = S.Mopt; Mraw = S.Mraw; %#ok<NASGU>
        suffix = ''; if strcmp(timescale, 'daily'); suffix = '_daily'; end
        fType = smart_model_name(S.model, timescale);
        save(fullfile(cfg.outDir, sprintf('beta_opt_results_hrs_WRR_%d%s.mat', fType, suffix)), ...
            'k', 'Mopt', 'Mraw');
    end
    fprintf('%-12s median k = %.3f, median R raw = %.3f, median R opt = %.3f\n', S.model, ...
        median(S.k(:), 'omitnan'), median(S.Mraw(:), 'omitnan'), median(S.Mopt(:), 'omitnan'));
end
