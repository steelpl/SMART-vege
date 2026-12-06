function L = smart_lai_model(k, X, Pc, Lc, model, clip)
%SMART_LAI_MODEL LAI estimated from rainfall and LAI/rainfall climatology.
%   L = smart_lai_model(k, X, Pc, Lc, model, clip)
%
%   k     : scalar or 1 x n (one value per pixel/column)
%   X     : T x n rainfall predictor (monthly rainfall, or trailing-window
%           mean of daily rainfall; see smart_predictor)
%   Pc    : T x n climatological rainfall of the calendar month of each step
%   Lc    : T x n climatological LAI of the calendar month of each step
%   model : 'power'       L = Lc*(X/Pc)^k
%           'linear'      L = k*(X - Pc) + Lc
%           'logistic'    L = 2*Lc / (1 + exp(-k*(X - Pc)))
%           'exponential' L = Lc/(1+k)^Pc * (1+k)^X
%           'raw'         power model with k = 1 and no clipping
%   clip  : true (default) bounds L to [0, 2*Lc] as in the published code
%
%   Operation order follows the original scalar code so that results agree
%   to floating-point round-off.

if nargin < 6 || isempty(clip); clip = true; end

switch lower(model)
    case 'power'
        L = Lc .* (X ./ Pc).^k;
    case 'raw'
        L = Lc .* (X ./ Pc).^1;
        clip = false;
    case 'linear'
        L = k .* (X - Pc) + Lc;
    case 'logistic'
        L = 2*Lc ./ (1 + exp(-k .* (X - Pc)));
    case 'exponential'
        L = Lc ./ (1 + k).^Pc .* (1 + k).^X;
    otherwise
        error('smart:model', 'Unknown model "%s".', model);
end

if clip
    upper = 2*Lc + zeros(size(L));   % expand to the size of L
    hi = L >= upper;                 % same branch logic as the original if/elseif
    lo = ~hi & L <= 0;
    L(hi) = upper(hi);
    L(lo) = 0;
end
end
