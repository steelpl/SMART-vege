function rmse = Cal_RMSE(obs,sim)

% For calculating RMSE from observation and simulation

try
tempDS = [obs, sim];

[any_nan_rows, ~] = find(isnan(tempDS));
tempDS(any_nan_rows,:) = [];

obs = tempDS(:,1); 
sim = tempDS(:,2); 

rmse=sqrt(sum((obs(:)-sim(:)).^2)/numel(obs));

catch
    rmse = NaN;
    return
    
end

end