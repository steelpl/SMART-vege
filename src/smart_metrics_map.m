function M = smart_metrics_map(LAIobs, LAIhat, meanLAI, cfg)
%SMART_METRICS_MAP R, MSE and number of pairs between observed and modelled LAI.
%   M = smart_metrics_map(LAIobs, LAIhat, meanLAI, cfg) for encoded
%   rows x cols x T tensors. Evaluated where ~isnan(meanLAI), as published.
%   M.R, M.MSE, M.N are rows x cols maps; MSE is the mean squared
%   difference over the valid pairs.
sz = size(meanLAI);
ids = find(~isnan(meanLAI));
nPix = numel(ids);
M.R = NaN(sz); M.MSE = NaN(sz); M.N = NaN(sz);
for c = 1:ceil(nPix/cfg.chunkSize)
    sel = ids((c-1)*cfg.chunkSize + 1 : min(c*cfg.chunkSize, nPix));
    Y = smart_pixels(LAIobs, sel, true, cfg);
    H = smart_pixels(LAIhat, sel, true, cfg);
    [r, n] = smart_corr(Y, H);
    d2 = (Y - H).^2;
    M.R(sel) = r;
    M.N(sel) = n;
    M.MSE(sel) = sum(d2, 1, 'omitnan') ./ n;
end
end
