function LAIhat = ref_lai_hat_daily(pDaily, pMonthly, pClimate, LAIClimate, DN_daily, DN_monthly, fType, k_grid_in)
% Reference: per-pixel loop copied from legacy/core/j2_cal_LAIhat_Revision_daily.m
% (k1..k4(row,col) replaced by the scalar k_grid_in). Used only by the tests.
n = 30;
LAIhat = NaN(size(pDaily));
for i = 1:size(pDaily,1)
    [y,m,~] = datevec(DN_daily(i,1));

    if m<10
        yyyymmdd = [num2str(y),'0',num2str(m),'01'];

    else
        yyyymmdd = [num2str(y),num2str(m),'01'];

    end
    tempDN = datenum(yyyymmdd,'yyyymmdd');

    startIdx = i-n+1; if startIdx< 1; startIdx=1; end
    avgP = nanmean(pDaily(startIdx:i,1));

    if fType == 0 % original raw
        k_grid = 1;
        pM = pMonthly(tempDN == DN_monthly,1);
        if pM == 0
            pM = 0.001;
        end
        tempLAI = LAIClimate(m,1)*(pM/pClimate(m,1))^k_grid;

    elseif fType == 1 % original cal
        k_grid = k_grid_in;
        pM = pMonthly(tempDN == DN_monthly,1);
        if pM == 0
            pM = 0.001;
        end
        tempLAI = LAIClimate(m,1)*(pM/pClimate(m,1))^k_grid;

    elseif fType == 2 % sigmoid
        k_grid = k_grid_in;
        tempLAI = 2*LAIClimate(m,1)/(1+exp(-k_grid*(avgP- pClimate(m,1))));

    elseif fType == 3 % exponential growth
        k_grid = k_grid_in;
        tempLAI = LAIClimate(m,1)/(1+k_grid)^pClimate(m,1)*(1+k_grid)^avgP;

    elseif fType == 4 % linear
        k_grid = k_grid_in;
        tempLAI = k_grid*(avgP- pClimate(m,1))+LAIClimate(m,1);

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
