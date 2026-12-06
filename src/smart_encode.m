function E = smart_encode(V, cls, cfg)
%SMART_ENCODE Scale and store as integer: round(V*scaleFactor), NaN -> fillValue.
%   E = smart_encode(V, cls, cfg) with cls e.g. 'int16' or 'int32'. Warns
%   when values saturate the integer class (int16 saturates at
%   32767/scaleFactor = 32.767 for scaleFactor = 1000).
nanMap = isnan(V);
Vs = V*cfg.scaleFactor;
nSat = nnz(Vs > double(intmax(cls)) | Vs < double(intmin(cls)));
if nSat > 0
    warning('smart:saturation', ...
        '%d value(s) saturate %s storage (|value| > %g).', ...
        nSat, cls, double(intmax(cls))/cfg.scaleFactor);
end
E = cast(Vs, cls);
E(nanMap) = cfg.fillValue;
end
