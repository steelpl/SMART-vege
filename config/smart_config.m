function cfg = smart_config()
%SMART_CONFIG Default settings for the SMART LAI parameterisation pipeline.
%   cfg = smart_config() returns the default configuration. Machine-specific
%   paths (local PC, HPC) should be set in config/smart_config_local.m, which
%   is git-ignored and receives and returns the cfg struct:
%
%       function cfg = smart_config_local(cfg)
%           cfg.dataDir = 'D:\SMART\data';
%       end

%% Paths
root = fileparts(fileparts(mfilename('fullpath')));
cfg.rootDir   = root;
cfg.dataDir   = fullfile(root, 'data');     % P_daily_cal.mat, LAI_mean_cal.tif, ...
cfg.outDir    = fullfile(root, 'results');  % calibration, LAI-hat and metric outputs
cfg.lcFile    = 'MODIS_LC_2012.tif';        % MODIS land cover on the LAI grid (in dataDir)
cfg.lcHdf     = fullfile('MODIS_LC', 'MCD12C1.A2012.hdf');

% Raw daily GeoTIFF folders (used by run_prepare_forcing only)
cfg.raw.rainDir = 'F:\02.Modified\Rainfall\AWAP_Rainfall';   % P_yyyymmdd.tif
cfg.raw.laiDir  = 'F:\02.Modified\VI\MCD15A2H_AUS_Daily';    % LAI_yyyymmdd.tif
cfg.raw.petDir  = 'F:\02.Modified\Reanalysis\AWRAL\PET';     % pet_yyyymmdd.tif
cfg.raw.laiHatDir = 'F:\02.Modified\VI\MCD15A2H_AUS_Daily_hat';

%% Periods (inclusive)
cfg.periods.cal = [datetime(2002,11,1), datetime(2009,12,31)];
cfg.periods.val = [datetime(2010,1,1),  datetime(2014,12,31)];
cfg.periods.all = [datetime(2002,11,1), datetime(2014,12,31)];

%% Storage encoding of the tensors (value*scaleFactor, NaN -> fillValue)
cfg.fillValue   = -9999;
cfg.scaleFactor = 1000;
% int16 saturates at 32.767 after scaling. Daily rainfall regularly exceeds
% 32.8 mm, so precipitation is stored as int32. Set to 'int16' only to
% reproduce the published (saturated) inputs.
cfg.storage.P      = 'int32';
cfg.storage.LAI    = 'int16';
cfg.storage.PET    = 'int16';
cfg.storage.LAIhat = 'int16';

%% Model
cfg.window  = 30;        % trailing window (days) of the daily rainfall predictor
cfg.pZero   = 0.001;     % replaces zero monthly rainfall in the power model
% The published daily code replaced zero monthly rainfall by pZero; the
% monthly code did not, which makes J(k) of the monthly power model
% discontinuous at k = 0 (0^0 = 1, 0^k = 0 for k > 0). true = apply the
% guard in both (recommended); false = reproduce the published monthly code.
cfg.monthlyZeroRainGuard = true;
cfg.kBounds = [0 3];     % bounds of k
cfg.k0      = 1;         % initial k (fmincon only)
cfg.lambda  = 0.01;      % ridge penalty in J = |1 - R| + lambda*k^2

%% Solver
% 'golden'  : grid scan + vectorised golden-section search over all pixels
%             of a chunk at once (default, fast, global on the grid)
% 'fminbnd' : per-pixel fminbnd
% 'fmincon' : per-pixel fmincon (active-set, x0 = k0), as in the published code
cfg.solver      = 'golden';
cfg.gridStep    = 0.05;  % grid spacing for the 'golden' pre-scan
cfg.tolK        = 1e-6;  % tolerance on k ('golden', 'fminbnd')
cfg.chunkSize   = 4096;  % pixels per vectorised block
cfg.useParallel = false; % parfor over pixels for 'fminbnd' / 'fmincon'
cfg.numWorkers  = [];    % [] = default pool size

%% Models, in the order used by the published daily analysis
cfg.models = {'power', 'logistic', 'exponential', 'linear'};

%% Backward compatibility
% Write result files under the published file names as well, so the legacy
% plotting scripts (legacy/plotting) can read them.
cfg.writeLegacyFiles = true;
% The published monthly LAI-hat script (h2) used the annual-mean rainfall in
% the power model, whereas the calibration used the monthly climatology.
% false = consistent formulation (recommended); true = reproduce h2.
cfg.legacy.monthlyPowerAnnualMeanP = false;

%% Local overrides
if exist('smart_config_local', 'file') == 2
    cfg = smart_config_local(cfg);
end
end
