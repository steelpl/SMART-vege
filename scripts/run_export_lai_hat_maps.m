%% run_export_lai_hat_maps.m
% Write daily LAI-hat GeoTIFFs (replaces k3_prepare_LAIhatMAP).

if exist('smart_config', 'file') ~= 2
    run(fullfile(fileparts(mfilename('fullpath')), '..', 'smart_setup.m'));
end
cfg = smart_config();

period = 'val';
fType  = 4;               % daily coding: 4 = linear (smart_model_name)

S = load(fullfile(cfg.outDir, sprintf('LAI_daily_hat_%s%d.mat', period, fType)));
[~, R] = readgeoraster(fullfile(cfg.dataDir, sprintf('LAI_mean_%s.tif', period)));
if ~exist(cfg.raw.laiHatDir, 'dir'); mkdir(cfg.raw.laiHatDir); end

for t = 1:numel(S.DN_daily)
    L = double(S.LAI_daily_hat(:, :, t));
    L(L == cfg.fillValue) = NaN;
    L = L/cfg.scaleFactor;
    geotiffwrite(fullfile(cfg.raw.laiHatDir, ['LAIhat_', datestr(S.DN_daily(t), 'yyyymmdd'), '.tif']), L, R);
end
