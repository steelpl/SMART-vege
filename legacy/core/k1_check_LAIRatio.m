clear; clc

load('LAI_climate_all.mat')
load('LAI_monthly_all.mat')

fillValue = -9999; scaleFactor = 1000;

LAI_monthly = double(LAI_monthly); LAI_monthly(LAI_monthly==fillValue) = NaN;
LAI_monthly = LAI_monthly/scaleFactor;


LAICli = NaN(size(LAI_monthly));
for i = 1:size(DN_monthly,1)
    [~,m,~] = datevec(DN_monthly(i,1));
    LAICli(:,:,i) = LAI_climate(:,:,m);
    
end

LAIratio = LAI_monthly./LAICli;

allRatio = LAIratio(:);
allRatio(isnan(allRatio)) = [];

boxplot(allRatio)
prctile(allRatio,99)
