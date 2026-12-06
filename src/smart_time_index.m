function ti = smart_time_index(DN_daily, DN_monthly)
%SMART_TIME_INDEX Calendar indices shared by all pixels.
%   ti = smart_time_index(DN_daily, DN_monthly) returns
%     ti.monthOfDay   : T_d x 1 calendar month (1-12) of each day
%     ti.monthOfMonth : T_m x 1 calendar month of each monthly step
%     ti.dayToMonth   : T_d x 1 row of DN_monthly containing each day
%   Either input may be empty. Replaces the per-day datevec/num2str/datenum
%   calls that the original code repeated for every pixel and every cost
%   function evaluation.

ti = struct('monthOfDay', [], 'monthOfMonth', [], 'dayToMonth', []);

if ~isempty(DN_daily)
    [yd, md] = datevec(DN_daily(:));
    ti.monthOfDay = md;
end
if ~isempty(DN_monthly)
    [ym, mm] = datevec(DN_monthly(:));
    ti.monthOfMonth = mm;
end
if ~isempty(DN_daily) && ~isempty(DN_monthly)
    [ok, ti.dayToMonth] = ismember(yd*100 + md, ym*100 + mm);
    if ~all(ok)
        error('smart:time', 'Some days have no matching month in DN_monthly.');
    end
end
end
