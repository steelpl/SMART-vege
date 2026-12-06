function eff = Cal_NSE(obs,sim)

% For calculating Nash-Sutcliffe efficiency (NSE) from observation and
% simulation

try
tempDS = [obs, sim];

[any_nan_rows, ~] = find(isnan(tempDS));
tempDS(any_nan_rows,:) = [];

obs = tempDS(:,1); 
sim = tempDS(:,2); 
meanSim = nanmean(sim);

de = obs - sim; de = de.*de; de = sum(de);
nu = obs-meanSim; nu = nu.*nu; nu = sum(nu);

eff = 1-de/nu;

catch
    eff = NaN;
    return
    
end

end

