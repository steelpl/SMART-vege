clear; close all; clc;
%% Scriped by : Seokhyeon Kim
%% Date : 27-11-2018
%% Matlab version : R201b
%% Objectives : to calibrate beta

%% User define

fillValue = -9999; scaleFactor = 1000;

n = 30;

period = 'val'; %'cal', 'val', 'all'

%% Data loading

load(['P_daily_', period, '.mat']); % P_daily
load(['P_monthly_', period, '.mat']); % P_monthly
load(['P_climate_', period, '.mat']); % P_climate

load(['LAI_climate_', period, '.mat']); % LAI_climate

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

%% Calculating LAI hat

for fType = 0 %0:original_raw,1:original_cal, 2:logistic, 3:exponential, 4: linear    
    
    LAI_daily_hat = fillValue*ones(nRows, nCols, size(DN_daily,1), 'int16');
    for row = 1:nRows
        disp([num2str(row), '/', num2str(nRows)])
        for col = 1:nCols
            
            if ~isnan(meanLAI(row,col)) && meanP(row,col) ~= 0 && LC(row,col) ~= 0
                
                pDaily = P_daily(row,col,:); pDaily = pDaily(:);
                pDaily = double(pDaily); pDaily(pDaily==fillValue) = NaN;
                pDaily = pDaily/scaleFactor;
                
                pMonthly = P_monthly(row,col,:); pMonthly = pMonthly(:);
                pMonthly = double(pMonthly); pMonthly(pMonthly==fillValue) = NaN;
                pMonthly = pMonthly/scaleFactor;
                
                pClimate = P_climate(row,col,:); pClimate = pClimate(:);
                
                LAIClimate = LAI_climate(row,col,:); LAIClimate = LAIClimate(:);
                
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
                        k_grid = k1(row,col);
                        pM = pMonthly(tempDN == DN_monthly,1);
                        if pM == 0
                            pM = 0.001;
                        end
                        tempLAI = LAIClimate(m,1)*(pM/pClimate(m,1))^k_grid;
                        
                    elseif fType == 2 % sigmoid
                        k_grid = k2(row,col);
                        tempLAI = 2*LAIClimate(m,1)/(1+exp(-k_grid*(avgP- pClimate(m,1))));
                        
                    elseif fType == 3 % exponential growth
                        k_grid = k3(row,col);
                        tempLAI = LAIClimate(m,1)/(1+k_grid)^pClimate(m,1)*(1+k_grid)^avgP;
                        
                    elseif fType == 4 % linear
                        k_grid = k4(row,col);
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
                nanIdx = isnan(LAIhat); LAIhat = int16(LAIhat*scaleFactor); LAIhat(nanIdx) = fillValue;
                LAI_daily_hat(row,col,:) = LAIhat;
                
            end
            
        end
    end
    
    % Saving results    
    save(['LAI_daily_hat_',period,num2str(fType),'.mat'],'LAI_daily_hat', 'DN_daily', '-v7.3');
    
end