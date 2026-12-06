clear; close all; clc;
%% Scriped by : Seokhyeon Kim
%% Date : 27-11-2018
%% Matlab version : R201b
%% Objectives : to calibrate beta

%% User define

fillValue = -9999; scaleFactor = 1000;

period = 'val'; %'cal', 'val', 'all'

for fType = 0%1:4 %0:original_raw,1:original_cal, 2: linear, 3:logistic, 4:exponential
    
    %% Initial setting
    
    load(['P_monthly_', period, '.mat']); % P_monthly
    
    load(['LAI_climate_', period, '.mat']); % LAI_climate
    load(['P_climate_', period, '.mat']); % P_climate
    
    fullPath='beta_opt_results_hrs_WRR_1.mat';
    m = matfile(fullPath); var_name = whos('-file',fullPath);
    eval(['k1 = m.',var_name(3).name,';']);
    
    fullPath='beta_opt_results_hrs_WRR_2.mat';
    m = matfile(fullPath); var_name = whos('-file',fullPath);
    eval(['k2 = m.',var_name(3).name,';']);
    
    fullPath='beta_opt_results_hrs_WRR_3.mat';
    m = matfile(fullPath); var_name = whos('-file',fullPath);
    eval(['k3 = m.',var_name(3).name,';']);
    
    fullPath='beta_opt_results_hrs_WRR_4.mat';
    m = matfile(fullPath); var_name = whos('-file',fullPath);
    eval(['k4 = m.',var_name(3).name,';']);
    
    clear fullPath m var_name
    
    [meanLAI,~] = geotiffread(['LAI_mean_',period,'.tif']);
    [LC,~] = geotiffread('MODIS_LC_2012.tif');
    [meanP,~] = geotiffread(['P_mean_',period,'.tif']);
    
    nRows = size(meanLAI,1); nCols = size(meanLAI,2);
    
    %% Optimizing beta
    
    LAI_monthly_hat = fillValue*ones(nRows, nCols, size(DN_monthly,1), 'int16');
    for row = 1:nRows
        disp([num2str(row), '/', num2str(nRows)])
        for col = 1:nCols
            
            if ~isnan(meanLAI(row,col)) && meanP(row,col) ~= 0 && LC(row,col) ~= 0
                
                pMonthly = P_monthly(row,col,:); pMonthly = pMonthly(:);
                pMonthly = double(pMonthly); pMonthly(pMonthly==fillValue) = NaN;
                pMonthly = pMonthly/scaleFactor;
                
                LAIClimate = LAI_climate(row,col,:); LAIClimate = LAIClimate(:);
                pClimate = P_climate(row,col,:); pClimate = pClimate(:);
                
                LAIhat = NaN(size(pMonthly));
                for i = 1:size(pMonthly,1)
                    [~,m,~] = datevec(DN_monthly(i,1));
                    
                    if fType == 0 % original raw
                        k_grid = 1;
                        tempLAI = LAIClimate(m,1)*(pMonthly(i,1)/pClimate(m,1))^k_grid;
                        
                    elseif fType == 1 % original cal
                        k_grid = k1(row,col);
                        tempLAI = LAIClimate(m,1)*(pMonthly(i,1)/nanmean(pClimate(:,1)))^k_grid;
                        %                     tempLAI = LAIClimate(m,1)*(pMonthly(i,1)/pClimate(m,1))^k_grid;
                        
                    elseif fType == 2 % linear
                        k_grid = k2(row,col);
                        tempLAI = k_grid*(pMonthly(i,1)- pClimate(m,1))+LAIClimate(m,1);
                        
                    elseif fType == 3 % sigmoid
                        k_grid = k3(row,col);
                        tempLAI = 2*LAIClimate(m,1)/(1+exp(-k_grid*(pMonthly(i,1)- pClimate(m,1))));
                        
                    elseif fType == 4 % exponential growth
                        k_grid = k4(row,col);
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
                nanIdx = isnan(LAIhat); LAIhat = int16(LAIhat*scaleFactor); LAIhat(nanIdx) = fillValue;
                LAI_monthly_hat(row,col,:) = LAIhat;
                
            end
            
        end
    end
    
    %% Saving results
    
    save(['LAI_monthly_hat_',period,num2str(fType),'.mat'],'LAI_monthly_hat', 'DN_monthly', '-v7.3');
    
end