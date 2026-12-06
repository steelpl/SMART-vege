clear; close all; clc;
%% Scriped by : Seokhyeon Kim
%% Date : 27-11-2018
%% Matlab version : R201b
%% Objectives : to calibrate beta

%% User define

period = 'cal'; %'cal', 'val', 'all'
fType = 1; %1:original, 2:logistic, 3:exponential

path = '/short/dm6/sk3755/SMART/';

fillValue = -9999; scaleFactor = 1000;

noWorkers = 48;

date_list = FUN_GenDateList(2000, 2020);
if strcmp(period, 'cal')
    startDate = 20021101; startInd = find(startDate == date_list(:,1));
    endDate = 20091231; endInd = find(endDate == date_list(:,1));
    
elseif strcmp(period, 'val')
    startDate = 20100101; startInd = find(startDate == date_list(:,1));
    endDate = 20141231; endInd = find(endDate == date_list(:,1));
    
elseif strcmp(period, 'all')
    startDate = 20021101; startInd = find(startDate == date_list(:,1));
    endDate = 20141231; endInd = find(endDate == date_list(:,1));
    
end
date_list_selected = date_list(startInd:endInd, :);

%% Initial setting

load([path,'LAI_daily_', period, '.mat']); % LAI_daily
load([path,'P_daily_', period, '.mat']); % P_daily

% load([path,'LAI_monthly_', period, '.mat']); % LAI_monthly
load([path,'P_monthly_', period, '.mat']); % P_monthly

load([path,'LAI_climate_', period, '.mat']); % LAI_climate
load([path,'P_climate_', period, '.mat']); % P_climate

[meanLAI,~] = geotiffread([path,'LAI_mean_',period,'.tif']);
[LC,~] = geotiffread([path,'MODIS_LC_2012.tif']);
[meanP,~] = geotiffread([path,'P_mean_',period,'.tif']);

Rlai = geotiffinfo([path,'LAI_mean_',period,'.tif']);
[lon,lat] = pixcenters(Rlai);
[LON, LAT] = meshgrid(lon, lat);

nRows = size(LAI_daily,1); nCols = size(LAI_daily,2);

%% Optimizing beta

% Optimization using "fmincon"
optOptions = optimoptions('fmincon','Algorithm','active-set','Display','off');
optOptions.UseParallel = 1;
% optOptions.FunctionTolerance = 1e-03;

k = NaN(nRows, nCols);
Mopt = NaN(nRows, nCols);
Mraw = NaN(nRows, nCols);

parfor (row = 1:nRows, noWorkers)
    tic
    for col = 1:nCols
        
        if ~isnan(meanLAI(row,col)) && meanP(row,col) ~= 0 && LC(row,col) ~= 0 %&& maskAll(row,col) == 1
            
            pDaily = P_daily(row,col,:); pDaily = pDaily(:);
            pDaily = double(pDaily); pDaily(pDaily==fillValue) = NaN;
            pDaily = pDaily/scaleFactor;
            
            pMonthly = P_monthly(row,col,:); pMonthly = pMonthly(:);
            pMonthly = double(pMonthly); pMonthly(pMonthly==fillValue) = NaN;
            pMonthly = pMonthly/scaleFactor;
            
            pClimate = P_climate(row,col,:); pClimate = pClimate(:);
            
            LAIDaily = LAI_daily(row,col,:); LAIDaily = LAIDaily(:);
            LAIDaily = double(LAIDaily); LAIDaily(LAIDaily==fillValue) = NaN;
            LAIDaily = LAIDaily/scaleFactor;
            
            %             LAIMonthly = LAI_monthly(row,col,:); LAIMonthly = LAIMonthly(:);
            %             LAIMonthly = double(LAIMonthly); LAIMonthly(LAIMonthly==fillValue) = NaN;
            %             LAIMonthly = LAIMonthly/scaleFactor;
            
            LAIClimate = LAI_climate(row,col,:); LAIClimate = LAIClimate(:);
            
            [kopt, Mo, Mr] =...
                opt_k_Revision_daily(optOptions, pDaily, pMonthly, pClimate,...
                LAIDaily, LAIClimate, DN_daily,DN_monthly, fType);
            
            k(row,col) = kopt;
            Mopt(row,col) = Mo;
            Mraw(row,col) = Mr;
            
            disp(' ')
            disp(['row: ',num2str(row), '/',num2str(nRows), ' col: ',num2str(col), '/',num2str(nCols)])
            disp(['k: ', num2str(kopt(1))])
            disp(['Mraw: ', num2str(Mr),'  Mopt: ', num2str(Mo)])
            disp(' ')
            
        end
        
    end
    toc
    
end

%% Saving results

save([path,'beta_opt_results_hrs_WRR_',num2str(fType),'_daily.mat'], 'k','Mopt','Mraw');