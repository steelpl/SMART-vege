function blk = smart_block(in, ids, cfg, needObs)
%SMART_BLOCK Decode the inputs of a block of pixels into T x n matrices.
%   blk = smart_block(in, ids, cfg, needObs) returns
%     blk.P     monthly rainfall (monthly) or struct .daily/.monthly (daily)
%     blk.Pc    T x n rainfall climatology of each step
%     blk.Lc    T x n LAI climatology of each step
%     blk.Pclim 12 x n rainfall climatology
%     blk.Y     T x n observed LAI (if needObs)
%     blk.month T x 1 calendar month of each step
if nargin < 4; needObs = true; end
Pclim = smart_pixels(in.P_climate, ids, false, cfg);
Lclim = smart_pixels(in.LAI_climate, ids, false, cfg);
if strcmp(in.timescale, 'daily')
    blk.P.daily   = smart_pixels(in.P_daily, ids, true, cfg);
    blk.P.monthly = smart_pixels(in.P_monthly, ids, true, cfg);
    blk.month = in.ti.monthOfDay;
else
    blk.P = smart_pixels(in.P_monthly, ids, true, cfg);
    blk.month = in.ti.monthOfMonth;
end
blk.Pclim = Pclim;
blk.Pc = Pclim(blk.month, :);
blk.Lc = Lclim(blk.month, :);
if needObs
    blk.Y = smart_pixels(in.LAI_obs, ids, true, cfg);
end
end
