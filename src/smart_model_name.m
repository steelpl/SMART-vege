function out = smart_model_name(in, timescale)
%SMART_MODEL_NAME Map between model names and the published fType codes.
%   name  = smart_model_name(fType, timescale)
%   fType = smart_model_name(name,  timescale)
%
%   The published scripts used different fType codes for the two
%   timescales:
%     fType     monthly (h1-h4)   daily (j1-j4)
%       0       raw               raw            (k = 1, no clipping)
%       1       power             power
%       2       linear            logistic
%       3       logistic          exponential
%       4       exponential       linear
switch lower(timescale)
    case 'monthly'; names = {'raw', 'power', 'linear', 'logistic', 'exponential'};
    case 'daily';   names = {'raw', 'power', 'logistic', 'exponential', 'linear'};
    otherwise; error('smart:timescale', 'timescale must be ''daily'' or ''monthly''.');
end
if isnumeric(in)
    out = names{in + 1};
else
    out = find(strcmpi(in, names)) - 1;
    if isempty(out); error('smart:model', 'Unknown model "%s".', in); end
end
end
