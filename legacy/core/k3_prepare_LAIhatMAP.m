clear; close all; clc;
%% Scriped by : Seokhyeon Kim
%% Date : 03-12-2018
%% Matlab version : R2018b
%% Objectives : to prepare LAI DS

%% User define

fillValue = -9999; scaleFactor = 1000;

period = 'val'; %'cal', 'val', 'all'

load('LAI_daily_hat_val4.mat') % LAI_daily_hat

inputLAI = 'F:\02.Modified\VI\MCD15A2H_AUS_Daily';
outputLAI = 'F:\02.Modified\VI\MCD15A2H_AUS_Daily_hat';

% To make the list of date from date to date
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

fileName = [inputLAI,'\LAI_',num2str(startDate),'.tif'];
[~,Ref] = geotiffread(fileName);

%% Generating datasets
k = 1;
for i = startInd:endInd
    yyyymmdd = date_list(i,1); % Number
    
    disp(num2str(yyyymmdd));
    
    tempLAI = LAI_daily_hat(:, : , k);
    
    tempLAI = double(tempLAI); tempLAI(tempLAI==fillValue) = NaN;
    tempLAI = tempLAI/scaleFactor;
    
    fileName = [outputLAI,'\LAIhat_',num2str(yyyymmdd),'.tif'];
    
    geotiffwrite(fileName,tempLAI,Ref)    
    
    k = k + 1;
    
end