clear; close all; clc;
%% Scriped by : Seokhyeon Kim
%% Date : 03-12-2018
%% Matlab version : R2018b
%% Objectives : to prepare P and LAI tensors

%% User define

fillValue = -9999; scaleFactor = 1000;

inputRain = 'F:\02.Modified\Rainfall\AWAP_Rainfall';
inputLAI = 'F:\02.Modified\VI\MCD15A2H_AUS_Daily';
inputPET = 'F:\02.Modified\Reanalysis\AWRAL\PET';

% To make the list of date from date to date
date_list = FUN_GenDateList(2002, 2018);

for period = {'val', 'all'} %{'cal', 'val', 'all'}
    
    if strcmp(period{1, 1}, 'cal')
        startDate = 20021101; startInd = find(startDate == date_list(:,1));
        endDate = 20091231; endInd = find(endDate == date_list(:,1));
        
    elseif strcmp(period{1, 1}, 'val')
        startDate = 20100101; startInd = find(startDate == date_list(:,1));
        endDate = 20141231; endInd = find(endDate == date_list(:,1));
        
    elseif strcmp(period{1, 1}, 'all')
        startDate = 20021101; startInd = find(startDate == date_list(:,1));
        endDate = 20141231; endInd = find(endDate == date_list(:,1));
        
    end
    date_list_selected = date_list(startInd:endInd, :);
    yyyymm = date_list_selected(:,end);
    yyyymm_unique = unique(yyyymm);
    
    DN_daily = [];
    DN_monthly = [];
    for i = 1:size(date_list_selected,1)
        tempDN = datenum(num2str(date_list_selected(i,1)), 'yyyymmdd');
        DN_daily = [DN_daily; tempDN];
        
        tempDN = datenum([num2str(date_list_selected(i,end)),'01'], 'yyyymmdd');
        DN_monthly = [DN_monthly; tempDN];
        
    end
    DN_monthly = unique(DN_monthly);
    
    
    fileName = [inputLAI,'\LAI_',num2str(startDate),'.tif'];
    [~,Ref] = geotiffread(fileName);
    noRows = Ref.RasterSize(1); noCols = Ref.RasterSize(2);
    
    Rlai = geotiffinfo(fileName);
    [lon,lat] = pixcenters(Rlai);
    [LONq, LATq] = meshgrid(lon, lat);
    
    if exist('MODIS_LC_2012.tif', 'file') == 0
        
        input_file = 'MODIS_LC/MCD12C1.A2012.hdf'; % loading MODIS LC in 0.05 degree
        LC_global = hdfread(input_file, 'Majority_Land_Cover_Type_1');
        LC_global = double(LC_global);
        
        lat = -90+0.05/2:0.05:90-0.05/2;
        lon = -180+0.05/2:0.05:180-0.05/2;
        [LON, LAT] = meshgrid(lon, lat); LAT = flipud(LAT);
        
        LC = interp2(LON,LAT,LC_global,LONq,LATq,'nearest');
        
        geotiffwrite('MODIS_LC_2012.tif', LC, Ref);
        
    else
        [LC,~] = geotiffread('MODIS_LC_2012.tif');
        
    end
    
    %% Daily datasets
    
    disp('processing daily data')
    
    P_daily = fillValue*ones(noRows,noCols,endInd-startInd+1,'int16');
    LAI_daily = fillValue*ones(noRows,noCols,endInd-startInd+1,'int16');
    PET_daily = fillValue*ones(noRows,noCols,endInd-startInd+1,'int16');
    
    k = 1;
    for i = startInd:endInd
        yyyymmdd = date_list(i,1); % Number
        
        disp(num2str(yyyymmdd));
        
        fileName = [inputRain,'\P_',num2str(yyyymmdd),'.tif'];
        VAR = geotiffinterp(fileName, LONq, LATq, 'neraest');
        nanMap = isnan(VAR); VAR = int16(VAR*scaleFactor); VAR(nanMap) = fillValue;
        P_daily(:,:,k) = VAR;
        
        fileName = [inputLAI,'\LAI_',num2str(yyyymmdd),'.tif'];
        [VAR,~] = geotiffread(fileName);
        nanMap = isnan(VAR); VAR = int16(VAR*scaleFactor); VAR(nanMap) = fillValue;
        LAI_daily(:,:,k) = VAR;
        
        fileName = [inputPET,'\pet_',num2str(yyyymmdd),'.tif'];
        VAR = geotiffinterp(fileName, LONq, LATq, 'neraest');
        nanMap = isnan(VAR); VAR = int16(VAR*scaleFactor); VAR(nanMap) = fillValue;
        PET_daily(:,:,k) = VAR;
        
        k = k+1;
        
    end
    
    save(['P_daily_', period{1, 1}, '.mat'], 'P_daily', 'DN_daily','-v7.3');
    save(['LAI_daily_', period{1, 1}, '.mat'], 'LAI_daily', 'DN_daily','-v7.3');
    save(['PET_daily_', period{1, 1}, '.mat'], 'PET_daily', 'DN_daily','-v7.3');
    
    % Save mean data
    P_daily = single(P_daily); P_daily(P_daily==fillValue) = NaN;
    meanValue = nanmean(P_daily,3); meanValue = single(meanValue); meanValue = meanValue/scaleFactor;
    geotiffwrite(['P_mean_',period{1, 1},'.tif'], meanValue, Ref);
    
    LAI_daily = single(LAI_daily); LAI_daily(LAI_daily==fillValue) = NaN;
    meanValue = nanmean(LAI_daily,3); meanValue = single(meanValue); meanValue = meanValue/scaleFactor;
    geotiffwrite(['LAI_mean_',period{1, 1},'.tif'], meanValue, Ref);
    
    PET_daily = single(PET_daily); PET_daily(PET_daily==fillValue) = NaN;
    meanValue = nanmean(PET_daily,3); meanValue = single(meanValue); meanValue = meanValue/scaleFactor;
    geotiffwrite(['PET_mean_',period{1, 1},'.tif'], meanValue, Ref);
    
    %% Monthly datasets
    
    disp('processing monthly data')
    
    P_monthly = fillValue*ones(noRows,noCols,size(yyyymm_unique,1),'int16');
    LAI_monthly = fillValue*ones(noRows,noCols,size(yyyymm_unique,1),'int16');
    PET_monthly = fillValue*ones(noRows,noCols,size(yyyymm_unique,1),'int16');
    
    for i = 1:size(yyyymm_unique,1)
        tempIdx = find(yyyymm_unique(i,1) == yyyymm);
        
        disp(num2str(date_list_selected(tempIdx(1,1),1)));
        
        % Precipitation
        tempP = P_daily(:,:,tempIdx);
        tempP = double(tempP);
        tempP(tempP==fillValue) = NaN;
        tempP = tempP/scaleFactor;
        tempP = nanmean(tempP, 3);
        nanMap = isnan(tempP); tempP = int16(tempP*scaleFactor); tempP(nanMap) = fillValue;
        P_monthly(:,:,i) = tempP;
        
        % LAI
        tempLAI = LAI_daily(:,:,tempIdx);
        tempLAI = double(tempLAI);
        tempLAI(tempLAI==fillValue) = NaN;
        tempLAI = tempLAI/scaleFactor;
        tempLAI = nanmean(tempLAI, 3);
        nanMap = isnan(tempLAI); tempLAI = int16(tempLAI*scaleFactor); tempLAI(nanMap) = fillValue;
        LAI_monthly(:,:,i) = tempLAI;
        
        % PET
        tempPET = PET_daily(:,:,tempIdx);
        tempPET = double(tempPET);
        tempPET(tempPET==fillValue) = NaN;
        tempPET = tempPET/scaleFactor;
        tempPET = nanmean(tempPET, 3);
        nanMap = isnan(tempPET); tempPET = int16(tempPET*scaleFactor); tempPET(nanMap) = fillValue;
        PET_monthly(:,:,i) = tempPET;
        
    end
    
    save(['P_monthly_', period{1, 1}, '.mat'], 'P_monthly', 'DN_monthly','-v7.3');
    save(['LAI_monthly_', period{1, 1}, '.mat'], 'LAI_monthly', 'DN_monthly','-v7.3');
    save(['PET_monthly_', period{1, 1}, '.mat'], 'PET_monthly', 'DN_monthly','-v7.3');
    
    %% Climatology datasets
    
    disp('processing climate data')
    
    P_climate = NaN(noRows,noCols,12);
    LAI_climate = NaN(noRows,noCols,12);
    PET_climate = NaN(noRows,noCols,12);
    
    for mm = 1:12
        
        disp(num2str(mm));
        
        tempP = P_daily(:,:,mm== date_list_selected(:,5));
        tempP = single(tempP); tempP(tempP==fillValue) = NaN;
        tempP = tempP/scaleFactor;
        P_climate(:,:,mm) = nanmean(tempP,3);
        
        tempLAI = LAI_daily(:,:,mm== date_list_selected(:,5));
        tempLAI = single(tempLAI); tempLAI(tempLAI==fillValue) = NaN;
        tempLAI = tempLAI/scaleFactor;
        LAI_climate(:,:,mm) = nanmean(tempLAI,3);
        
        tempPET = PET_daily(:,:,mm== date_list_selected(:,5));
        tempPET = single(tempPET); tempPET(tempPET==fillValue) = NaN;
        tempPET = tempPET/scaleFactor;
        PET_climate(:,:,mm) = nanmean(tempPET,3);
        
    end
    
    save(['P_climate_', period{1, 1}, '.mat'], 'P_climate', '-v7.3');
    save(['LAI_climate_', period{1, 1}, '.mat'], 'LAI_climate','-v7.3');
    save(['PET_climate_', period{1, 1}, '.mat'], 'PET_climate','-v7.3');
    
end