%% run_prepare_forcing.m
% Build the daily, monthly and climatological rainfall, LAI and PET tensors
% on the LAI grid (replaces g1_prepare_ForcingData).
%
% Changes from g1 (see CHANGES.md):
%  - rainfall stored as cfg.storage.P (int32 by default); int16 saturated
%    daily rainfall above 32.767 mm
%  - FUN_GenDateList dependency removed (datetime)
%  - geotiffinterp (third party) replaced by readgeoraster + geointerp,
%    nearest neighbour; the GeoTIFF missing-data value is set to NaN
%  - monthly means, climatology and period means computed in one pass over
%    months, without converting the full daily tensor to floating point
%  - optional parfor over days for reading (cfg.useParallel)
%
% Outputs (cfg.dataDir), unchanged names and variables:
%  P|LAI|PET_daily_<period>.mat   (<var>_daily, DN_daily)
%  P|LAI|PET_monthly_<period>.mat (<var>_monthly, DN_monthly)
%  P|LAI|PET_climate_<period>.mat (<var>_climate, rows x cols x 12)
%  P|LAI|PET_mean_<period>.tif

if exist('smart_config', 'file') ~= 2
    run(fullfile(fileparts(mfilename('fullpath')), '..', 'smart_setup.m'));
end
cfg = smart_config();
periods = {'cal', 'val', 'all'};
if ~exist(cfg.dataDir, 'dir'); mkdir(cfg.dataDir); end

vars = struct( ...
    'name',  {'P',             'LAI',          'PET'}, ...
    'dir',   {cfg.raw.rainDir, cfg.raw.laiDir, cfg.raw.petDir}, ...
    'pref',  {'P_',            'LAI_',         'pet_'}, ...
    'cls',   {cfg.storage.P,   cfg.storage.LAI, cfg.storage.PET}, ...
    'regrid',{true,            false,          true});

for ip = 1:numel(periods)
    period = periods{ip};
    d = (cfg.periods.(period)(1):cfg.periods.(period)(2)).';
    T = numel(d);
    DN_daily = datenum(d);
    ym = year(d)*100 + month(d);
    [ymU, ~, d2m] = unique(ym);
    DN_monthly = datenum(floor(ymU/100), mod(ymU, 100), 1);
    moy = month(datetime(DN_monthly, 'ConvertFrom', 'datenum'));
    nM = numel(ymU);
    dstr = cellstr(string(d, 'yyyyMMdd'));

    % Target grid = LAI grid
    [~, R] = readgeoraster(fullfile(cfg.raw.laiDir, ['LAI_', dstr{1}, '.tif']));
    [LATq, LONq] = geographicGrid(R);
    nr = R.RasterSize(1); nc = R.RasterSize(2);

    % Land cover (MODIS MCD12C1 2012, 0.05 deg, nearest neighbour)
    lcPath = fullfile(cfg.dataDir, cfg.lcFile);
    if ~exist(lcPath, 'file')
        LCg = double(hdfread(cfg.lcHdf, 'Majority_Land_Cover_Type_1'));
        lat = -90 + 0.05/2 : 0.05 : 90 - 0.05/2;
        lon = -180 + 0.05/2 : 0.05 : 180 - 0.05/2;
        [LON, LAT] = meshgrid(lon, lat); LAT = flipud(LAT);
        geotiffwrite(lcPath, interp2(LON, LAT, LCg, LONq, LATq, 'nearest'), R);
    end

    for iv = 1:numel(vars)
        v = vars(iv);
        fprintf('[%s] %s: reading %d days\n', period, v.name, T);
        files = fullfile(v.dir, strcat(v.pref, dstr, '.tif'));
        info = georasterinfo(files{1});
        mdi = info.MissingDataIndicator;

        % Daily tensor
        D = repmat(cast(cfg.fillValue, v.cls), nr, nc, T);
        if cfg.useParallel
            parfor t = 1:T
                D(:, :, t) = smart_encode(read_on_grid(files{t}, mdi, v.regrid, LATq, LONq), v.cls, cfg);
            end
        else
            for t = 1:T
                D(:, :, t) = smart_encode(read_on_grid(files{t}, mdi, v.regrid, LATq, LONq), v.cls, cfg);
            end
        end

        % Monthly means, climatology and period mean in one pass
        Mo = repmat(cast(cfg.fillValue, v.cls), nr, nc, nM);
        sumC = zeros(nr, nc, 12); cntC = zeros(nr, nc, 12);
        for i = 1:nM
            X = double(D(:, :, d2m == i));
            X(X == cfg.fillValue) = NaN;
            X = X/cfg.scaleFactor;
            Mo(:, :, i) = smart_encode(mean(X, 3, 'omitnan'), v.cls, cfg);
            sumC(:, :, moy(i)) = sumC(:, :, moy(i)) + sum(X, 3, 'omitnan');
            cntC(:, :, moy(i)) = cntC(:, :, moy(i)) + sum(~isnan(X), 3);
        end
        Cl = sumC./cntC;                                 % NaN where no data
        meanV = single(sum(sumC, 3)./sum(cntC, 3));

        % Save with the published names
        S = struct();
        S.([v.name, '_daily']) = D; S.DN_daily = DN_daily;
        save(fullfile(cfg.dataDir, sprintf('%s_daily_%s.mat', v.name, period)), '-struct', 'S', '-v7.3');
        S = struct();
        S.([v.name, '_monthly']) = Mo; S.DN_monthly = DN_monthly;
        save(fullfile(cfg.dataDir, sprintf('%s_monthly_%s.mat', v.name, period)), '-struct', 'S', '-v7.3');
        S = struct();
        S.([v.name, '_climate']) = Cl;
        save(fullfile(cfg.dataDir, sprintf('%s_climate_%s.mat', v.name, period)), '-struct', 'S', '-v7.3');
        geotiffwrite(fullfile(cfg.dataDir, sprintf('%s_mean_%s.tif', v.name, period)), meanV, R);
        clear D Mo S X
    end
end

function V = read_on_grid(file, mdi, regrid, LATq, LONq)
% Read a GeoTIFF, set the missing-data value to NaN and, if regrid is true,
% sample it on the target grid by nearest neighbour.
[Z, Rz] = readgeoraster(file);
Z = double(Z);
if ~isempty(mdi); Z(Z == mdi) = NaN; end
if regrid
    V = geointerp(Z, Rz, LATq, LONq, 'nearest');
else
    V = Z;
end
end
