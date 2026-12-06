function LAIhat = ref_lai_hat_monthly(pMonthly, pClimate, LAIClimate, DN_monthly, fType, k_grid_in)
% Reference: per-pixel loop copied from legacy/core/h2_cal_LAIhat_Revision_monthly.m
% (k1..k4(row,col) replaced by the scalar k_grid_in). Used only by the tests.
LAIhat = NaN(size(pMonthly));
for i = 1:size(pMonthly,1)
    [~,m,~] = datevec(DN_monthly(i,1));

    if fType == 0 % original raw
        k_grid = 1;
        tempLAI = LAIClimate(m,1)*(pMonthly(i,1)/pClimate(m,1))^k_grid;

    elseif fType == 1 % original cal
        k_grid = k_grid_in;
        tempLAI = LAIClimate(m,1)*(pMonthly(i,1)/nanmean(pClimate(:,1)))^k_grid;

    elseif fType == 2 % linear
        k_grid = k_grid_in;
        tempLAI = k_grid*(pMonthly(i,1)- pClimate(m,1))+LAIClimate(m,1);

    elseif fType == 3 % sigmoid
        k_grid = k_grid_in;
        tempLAI = 2*LAIClimate(m,1)/(1+exp(-k_grid*(pMonthly(i,1)- pClimate(m,1))));

    elseif fType == 4 % exponential growth
        k_grid = k_grid_in;
        tempLAI = LAIClimate(m,1)/(1+k_grid)^pClimate(m,1)*(1+k_grid)^pMonthly(i,1);

    end

    if fType ~= 0
        if tempLAI >=2*LAIClimate(m,1)
            tempLAI = 2*LAIClimate(m,1);

        elseif tempLAI <=0
            tempLAI = 0;

        end
    end

    LAIhat(i,1) = tempLAI;

end
end
