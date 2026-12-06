function [kopt, Mo, Mr] = ...
    opt_k_Revision_monthly(optOptions, pMonthly, pClimate, LAIMonthly, LAIClimate,DN_monthly,fType)

% Calculating optimal results
LAIraw = calLAI_raw(pMonthly, pClimate,LAIClimate,DN_monthly);
Mr = corr(LAIMonthly, LAIraw, 'rows', 'pairwise');

Aeq = []; beq = [];
lb = 0; ub = 3;
par0 = 1;

try
% fimicon
kopt = fmincon(@(x)fun_cost(x, pMonthly, pClimate, LAIMonthly, LAIClimate,DN_monthly,fType),...
    par0, [], [], Aeq, beq, lb, ub, [], optOptions);

% Calculating optimal results
[~, Mo,~] = fun_cost(kopt,pMonthly, pClimate, LAIMonthly, LAIClimate,DN_monthly,fType);

catch
    kopt = NaN;
    Mo = NaN;

end

end

function [J, Ms, LAIhat] = fun_cost(para, pMonthly, pClimate, LAIMonthly, LAIClimate,DN_monthly,fType)

LAIhat = calLAI(para, pMonthly, pClimate, LAIClimate,DN_monthly,fType);

try    
    M1 = corr(LAIMonthly, LAIhat, 'rows', 'pairwise');
    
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


function LAIhat = calLAI(k, pMonthly, pClimate, LAIClimate,DN_monthly,fType)

LAIhat = NaN(size(pMonthly));
for i = 1:size(pMonthly,1)
    [~,m,~] = datevec(DN_monthly(i,1));
    
    if fType == 1 % original
%         tempLAI = LAIClimate(m,1)*(pMonthly(i,1)/nanmean(pClimate(:,1)))^k;
        tempLAI = LAIClimate(m,1)*(pMonthly(i,1)/pClimate(m,1))^k;
        
    elseif fType == 2 % linear        
        tempLAI = k*(pMonthly(i,1)- pClimate(m,1))+LAIClimate(m,1);
        
    elseif fType == 3 % sigmoid
        tempLAI = 2*LAIClimate(m,1)/(1+exp(-k*(pMonthly(i,1)- pClimate(m,1))));
        
    elseif fType == 4 % exponential growth
        tempLAI = LAIClimate(m,1)/(1+k)^pClimate(m,1)*(1+k)^pMonthly(i,1);
        
    end
    
    if tempLAI >=2*LAIClimate(m,1)
        tempLAI = 2*LAIClimate(m,1);
        
    elseif tempLAI <=0
        tempLAI = 0;
        
    end
    
    LAIhat(i,1) = tempLAI;
    
end

end


function LAImonth = calLAI_raw(pMonthly, pClimate,LAIClimate,DN_monthly)

beta = 1;
LAImonth = NaN(size(pMonthly));
for i = 1:size(pMonthly,1)
    [~,m,~] = datevec(DN_monthly(i,1));
    LAImonth(i,1) = LAIClimate(m,1)*(pMonthly(i,1)/pClimate(m,1))^beta;
    
end

% LAI = [];
% for i = 1 : length(uniq_yr)
%     ind = find(yr == uniq_yr(i));
%     tmp_month = month(ind);
%     tmp_var = var(ind);
%     
%     for j = 1 : 12
%         tmp_var(tmp_month == j,1) = LAI_month(i,j);        
%         
%     end
%     LAI = [LAI;tmp_var];
%     
% end

end