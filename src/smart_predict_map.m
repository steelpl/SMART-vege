function LAIhat = smart_predict_map(in, model, kmap, cfg)
%SMART_PREDICT_MAP Apply calibrated k to produce the LAI-hat tensor.
%   LAIhat = smart_predict_map(in, model, kmap, cfg)
%   in     : smart_load_inputs(cfg, period, timescale, false)
%   model  : 'raw' | 'power' | 'linear' | 'logistic' | 'exponential'
%   kmap   : rows x cols calibrated k (ignored for 'raw')
%   LAIhat : rows x cols x T encoded with cfg.storage.LAIhat, fillValue
%            outside the valid pixels
%
%   With cfg.legacy.monthlyPowerAnnualMeanP = true, the monthly power model
%   uses the annual-mean rainfall in place of the monthly climatology, as
%   in the published h2 script (the calibration did not).

sz = size(in.meanLAI);
if strcmp(in.timescale, 'daily'); T = numel(in.DN_daily); else; T = numel(in.DN_monthly); end
ids = find(~isnan(in.meanLAI) & in.meanP ~= 0 & in.LC ~= 0);
nPix = numel(ids);
cls = cfg.storage.LAIhat;

LAIhat = repmat(cast(cfg.fillValue, cls), sz(1)*sz(2), T);
for c = 1:ceil(nPix/cfg.chunkSize)
    sel = ids((c-1)*cfg.chunkSize + 1 : min(c*cfg.chunkSize, nPix));
    blk = smart_block(in, sel, cfg, false);
    X = smart_predictor(in.timescale, model, in.ti, blk.P, cfg);
    Pc = blk.Pc;
    if strcmpi(model, 'raw')
        k = 1;
    else
        k = kmap(sel).';
        if strcmpi(model, 'power') && strcmp(in.timescale, 'monthly') ...
                && cfg.legacy.monthlyPowerAnnualMeanP
            Pc = repmat(mean(blk.Pclim, 1, 'omitnan'), size(X, 1), 1);
        end
    end
    L = smart_lai_model(k, X, Pc, blk.Lc, model);
    LAIhat(sel, :) = smart_encode(L, cls, cfg).';
end
LAIhat = reshape(LAIhat, sz(1), sz(2), T);
end
