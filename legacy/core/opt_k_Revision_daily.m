function [kopt, Mo, Mr] = ...
    opt_k_Revision_daily(optOptions,pDaily, pMonthly, pClimate,...
                LAIDaily, LAIClimate, DN_daily,DN_monthly, fType)

% Calculating optimal results
LAIraw = calLAI_raw(pDaily,pMonthly, pClimate,LAIClimate,DN_daily,DN_monthly);
Mr = corr(LAIDaily, LAIraw, 'rows', 'pairwise');

Aeq = []; beq = [];
lb = 0; ub = 3;
par0 = 1;

try
% fimicon
kopt = fmincon(@(x)fun_cost(x, pDaily,pMonthly, pClimate, LAIDaily,LAIClimate,DN_daily,DN_monthly,fType),...
    par0, [], [], Aeq, beq, lb, ub, [], optOptions);

% Calculating optimal results
[~, Mo,~] = fun_cost(kopt,pDaily,pMonthly, pClimate, LAIDaily,LAIClimate,DN_daily,DN_monthly,fType);

catch
    kopt = NaN;
    Mo = NaN;

end

end

function [J, Ms, LAIhat] = fun_cost(para, pDaily,pMonthly, pClimate, LAIDaily, LAIClimate,DN_daily, DN_monthly,fType)

LAIhat = calLAI(para, pDaily,pMonthly, pClimate,LAIClimate,DN_daily,DN_monthly,fType);

try    
    M1 = corr(LAIDaily, LAIhat, 'rows', 'pairwise');
    
catch
    M1 = NaN;
    
end

X = [1,M1];
[any_nan_rows,~] = find(isnan(X));
X(any_nan_rows, :) = [];
J = pdist(X');

J = J + 0.01*sum(para.^2);

Ms = M1;

end


function LAIhat = calLAI(k, pDaily,pMonthly, pClimate,LAIClimate,DN_daily,DN_monthly,fType)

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
    
    if fType == 1 % original
        pM = pMonthly(tempDN == DN_monthly,1);
        if pM == 0
            pM = 0.001;
        end
        tempLAI = LAIClimate(m,1)*(pM/pClimate(m,1))^k;
            
    elseif fType == 2 % sigmoid
        tempLAI = 2*LAIClimate(m,1)/(1+exp(-k*(avgP- pClimate(m,1))));
        
    elseif fType == 3 % exponential growth
        tempLAI = LAIClimate(m,1)/(1+k)^pClimate(m,1)*(1+k)^avgP;
        
    elseif fType == 4 % linear growth        
        tempLAI = k*(avgP- pClimate(m,1))+LAIClimate(m,1);
        
    end
    
    if tempLAI >=2*LAIClimate(m,1)
        tempLAI = 2*LAIClimate(m,1);
        
    elseif tempLAI <=0
        tempLAI = 0;
        
    end
    
    LAIhat(i,1) = tempLAI;
    
end

end


function LAIdaily = calLAI_raw(pDaily,pMonthly, pClimate,LAIClimate,DN_daily,DN_monthly)

beta = 1;
LAIdaily = NaN(size(pDaily));
for i = 1:size(pDaily,1)
    [y,m,~] = datevec(DN_daily(i,1));
    
    if m<10
        yyyymmdd = [num2str(y),'0',num2str(m),'01'];
        
    else
        yyyymmdd = [num2str(y),num2str(m),'01'];
        
    end
    tempDN = datenum(yyyymmdd,'yyyymmdd');
    
    pM = pMonthly(tempDN == DN_monthly,1);
    if pM == 0
        pM = 0.001;
    end
    
    LAIdaily(i,1) = LAIClimate(m,1)*(pM/pClimate(m,1))^beta;
    
end

end