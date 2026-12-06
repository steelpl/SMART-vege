function res = smart_calibrate_map(in, models, cfg)
%SMART_CALIBRATE_MAP Calibrate k for all valid pixels and several models.
%   res = smart_calibrate_map(in, models, cfg)
%   in     : smart_load_inputs(cfg, period, timescale)
%   models : cell array, e.g. cfg.models
%   res(m) : struct with fields model, k, Mopt (R at k), Mraw (R of the raw
%            model, k = 1), J, timescale, period, solver
%
%   Valid pixels: ~isnan(meanLAI) & meanP ~= 0 & LC ~= 0 (as published).
%   Pixels are processed in blocks of cfg.chunkSize; inputs of a block are
%   decoded once and shared by all models.

if ischar(models); models = {models}; end
sz = size(in.meanLAI);
ids = find(~isnan(in.meanLAI) & in.meanP ~= 0 & in.LC ~= 0);
nPix = numel(ids);
nChunk = ceil(nPix/cfg.chunkSize);

Mraw = NaN(sz);
for m = 1:numel(models)
    res(m).model = models{m}; %#ok<AGROW>
    res(m).k = NaN(sz); res(m).Mopt = NaN(sz); res(m).J = NaN(sz);
end

if cfg.useParallel && ~strcmpi(cfg.solver, 'golden') && isempty(gcp('nocreate'))
    if isempty(cfg.numWorkers); parpool('local'); else; parpool('local', cfg.numWorkers); end
end

fprintf('Calibrating %d pixels (%s, %s, solver = %s) in %d block(s)\n', ...
    nPix, in.timescale, in.period, cfg.solver, nChunk);
t0 = tic;
for c = 1:nChunk
    sel = ids((c-1)*cfg.chunkSize + 1 : min(c*cfg.chunkSize, nPix));
    blk = smart_block(in, sel, cfg, true);

    Xr = smart_predictor(in.timescale, 'raw', in.ti, blk.P, cfg);
    Mraw(sel) = smart_corr(blk.Y, smart_lai_model(1, Xr, blk.Pc, blk.Lc, 'raw'));

    for m = 1:numel(models)
        X = smart_predictor(in.timescale, models{m}, in.ti, blk.P, cfg);
        [k, R, J] = smart_calibrate(blk.Y, X, blk.Pc, blk.Lc, models{m}, cfg);
        res(m).k(sel) = k; res(m).Mopt(sel) = R; res(m).J(sel) = J;
    end
    fprintf('  block %d/%d done, %.1f s elapsed\n', c, nChunk, toc(t0));
end

for m = 1:numel(models)
    res(m).Mraw = Mraw;
    res(m).timescale = in.timescale;
    res(m).period = in.period;
    res(m).solver = cfg.solver;
end
end
