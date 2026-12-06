function [X, month] = smart_predictor(timescale, model, ti, P, cfg)
%SMART_PREDICTOR Rainfall predictor and calendar month of each time step.
%   [X, month] = smart_predictor(timescale, model, ti, P, cfg)
%
%   timescale 'monthly': P is the monthly rainfall (T_m x n); X = P. With
%       cfg.monthlyZeroRainGuard, zero rainfall is replaced by cfg.pZero in
%       the 'power' and 'raw' models, as in the daily code.
%   timescale 'daily'  : P is a struct with fields
%                          .daily   (T_d x n) daily rainfall
%                          .monthly (T_m x n) monthly rainfall
%       'power'/'raw'  : X = rainfall of the month containing each day,
%                        with exact zeros replaced by cfg.pZero
%       other models   : X = trailing cfg.window-day mean of daily rainfall,
%                        NaNs omitted, window shortened at the start
%   ti is the output of smart_time_index; month is T x 1.

switch lower(timescale)
    case 'monthly'
        X = P;
        month = ti.monthOfMonth;
        if cfg.monthlyZeroRainGuard && any(strcmpi(model, {'power', 'raw'}))
            X(X == 0) = cfg.pZero;
        end

    case 'daily'
        month = ti.monthOfDay;
        if any(strcmpi(model, {'power', 'raw'}))
            X = P.monthly(ti.dayToMonth, :);
            X(X == 0) = cfg.pZero;
        else
            X = movmean(P.daily, [cfg.window - 1, 0], 1, 'omitnan', ...
                'Endpoints', 'shrink');
        end

    otherwise
        error('smart:timescale', 'timescale must be ''daily'' or ''monthly''.');
end
end
