function in = smart_load_inputs(cfg, period, timescale, needObs)
%SMART_LOAD_INPUTS Load the tensors and maps written by run_prepare_forcing.
%   in = smart_load_inputs(cfg, period, timescale, needObs)
%   period    : 'cal' | 'val' | 'all'
%   timescale : 'daily' | 'monthly'
%   needObs   : load observed LAI (default true; false for prediction)
%
%   Files are read with load() into structs, so no variables are created
%   implicitly and the inputs can be passed to functions and workers.

if nargin < 4; needObs = true; end
f = @(name) fullfile(cfg.dataDir, name);
in.period = period;
in.timescale = lower(timescale);

S = load(f(sprintf('P_monthly_%s.mat', period)));
in.P_monthly = S.P_monthly;  in.DN_monthly = S.DN_monthly(:);
S = load(f(sprintf('P_climate_%s.mat', period)));    in.P_climate = S.P_climate;
S = load(f(sprintf('LAI_climate_%s.mat', period)));  in.LAI_climate = S.LAI_climate;

if strcmp(in.timescale, 'daily')
    S = load(f(sprintf('P_daily_%s.mat', period)));
    in.P_daily = S.P_daily;  in.DN_daily = S.DN_daily(:);
    if needObs
        S = load(f(sprintf('LAI_daily_%s.mat', period)));  in.LAI_obs = S.LAI_daily;
    end
else
    in.P_daily = [];  in.DN_daily = [];
    if needObs
        S = load(f(sprintf('LAI_monthly_%s.mat', period))); in.LAI_obs = S.LAI_monthly;
    end
end

[in.meanLAI, in.R] = readgeoraster(f(sprintf('LAI_mean_%s.tif', period)));
in.meanP = readgeoraster(f(sprintf('P_mean_%s.tif', period)));
in.LC    = readgeoraster(f(cfg.lcFile));
in.ti    = smart_time_index(in.DN_daily, in.DN_monthly);
end
