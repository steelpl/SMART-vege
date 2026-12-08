function S = make_synthetic(nPix, d1, d2, seed)
%MAKE_SYNTHETIC Synthetic rainfall/LAI data with the structure of the SMART inputs.
%   S = make_synthetic(nPix, d1, d2, seed) returns T x n daily and monthly
%   rainfall and LAI, 12 x n climatologies and date numbers. Values are
%   quantised to 1/1000 as in the int storage. Pixel 1 has no LAI, pixel 2
%   has constant LAI, pixel 3 has a month without rain, pixel 4 has extreme
%   daily rainfall (> 32.767 mm). Base MATLAB only (rand_gamma, no gamrnd).
rng(seed);
d = (d1:d2).';
T = numel(d);
S.DN_daily = datenum(d);
ym = year(d)*100 + month(d);
[ymU, ~, d2m] = unique(ym);
S.DN_monthly = datenum(floor(ymU/100), mod(ymU, 100), 1);
moy = month(d);
q = @(x) round(x*1000)/1000;

phase = 2*pi*rand(1, nPix);
pw = 0.25 + 0.15*cos(2*pi*(moy - 1)/12 + phase);
Pd = (rand(T, nPix) < pw) .* rand_gamma(0.7, 8 + 10*rand(1, nPix), [T nPix]);
Pd(:, 3) = Pd(:, 3) .* (d2m ~= 5);       % one dry month
Pd(10:12, 4) = [45; 80; 120];             % extreme rainfall
Pd = q(Pd);
Pd(rand(T, nPix) < 0.01) = NaN;

nM = numel(ymU);
Pm = NaN(nM, nPix);
for i = 1:nM; Pm(i, :) = q(mean(Pd(d2m == i, :), 1, 'omitnan')); end
Pclim = NaN(12, nPix);
for mm = 1:12; Pclim(mm, :) = mean(Pd(moy == mm, :), 1, 'omitnan'); end

Lc0 = 1.5 + 1.0*cos(2*pi*(1:12).'/12 + phase);
ktrue = 0.2 + 1.5*rand(1, nPix);
drv = movmean(Pd, [29 0], 1, 'omitnan') ./ Pclim(moy, :);
Ltrue = Lc0(moy, :) .* drv.^ktrue;
Ltrue = min(Ltrue, 2*Lc0(moy, :));
Ld = Ltrue + 0.25*randn(T, nPix);
Ld(Ld < 0) = 0;
Ld = q(Ld);
Ld(rand(T, nPix) < 0.15) = NaN;
Ld(:, 1) = NaN;                          % no LAI
Ld(:, 2) = 1.234;                        % constant LAI

Lm = NaN(nM, nPix);
for i = 1:nM; Lm(i, :) = q(mean(Ld(d2m == i, :), 1, 'omitnan')); end
Lclim = NaN(12, nPix);
for mm = 1:12; Lclim(mm, :) = mean(Ld(moy == mm, :), 1, 'omitnan'); end

S.Pd = Pd; S.Pm = Pm; S.Pclim = Pclim;
S.Ld = Ld; S.Lm = Lm; S.Lclim = Lclim;
S.ktrue = ktrue;
end
