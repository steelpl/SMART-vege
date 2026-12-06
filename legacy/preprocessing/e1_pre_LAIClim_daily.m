clear; close all; clc;
%% Scriped by : Seokhyeon Kim
%% Date : 31-05-2017
%% Matlab version : R2017a
%% Objectives : to prepare Monthly_LAI.csv

%% Initial setting

no_workers = 10; % Number of workers

dataFolder = 'F:\02.Modified\MCD15A2H_AUS_Daily';
ouputFld = 'LAI_DS_MODIS';
if ~exist(ouputFld, 'dir'); mkdir(ouputFld); end

Shp = shaperead('HRS_shape\HRS_222_WGS84.shp'); % Shape file of all HRSs
ListShp = {Shp.Station_Nu};

% To make the list of date from date to date
date_list = FUN_GenDateList(2000, 2020);
startInd = find(20021101 == date_list(:,1)); endInd = find(20091231 == date_list(:,1));
date_list_selected = date_list(startInd:endInd,:);

%% Preparing mask maps at LAI scale

disp('Preparing mask maps at LAI scale')

folderList = dir([dataFolder,'/*.tif']);
Rlai = geotiffinfo([folderList(1).folder,'/',folderList(1).name]);
[lon,lat] = pixcenters(Rlai); [LON, LAT] = meshgrid(lon,lat);

maskAll = NaN(size(LON,1),size(LON,2),size(ListShp,2));
for i = 1:size(ListShp,2)
    
    %     stnID = stnID{1, 1};
        
    rx = Shp(i).X(1:end-1);
    ry = Shp(i).Y(1:end-1);
    
    % preparing basin mask for each data by using any of data file
    tempMask = inpolygon(LON,LAT,rx,ry);
    tempMask = double(tempMask);
    if sum(tempMask(:)) == 0
        stn_lon = nanmean(rx);
        [~, stn_col] = min(abs(lon - stn_lon));
        
        stn_lat = nanmean(ry);
        [~, stn_row] = min(abs(lat - stn_lat));
        
        tempMask(stn_row, stn_col) = 1;
        
    end
    
    maskAll(:,:,i) = tempMask;
    
end

%%  Preparing mask maps at LAI scale

disp('Preparing LCs at LAI scale')

LCs = NaN(size(LON,1),size(LON,2),size(ListShp,2));
for i = 1:size(ListShp,2)
    tic
    saveFolder = ['Inputs\',ListShp{1,i}];
    
    LCtemp = geotiffinterp([saveFolder,'\LC_MODIS_WGS84.tif'], LON, LAT, 'nearest');
    %     LCtemp = geotiffinterp([saveFolder,'\LC_WGS84.tif'], LON, LAT, 'nearest');
    LCs(:,:,i) = LCtemp;
    toc
    
end

%% Preparing LAI time series for each catchment by LC

disp('Preparing LAI time series for each catchment by LC')

parPool = gcp('nocreate');
if isempty(parPool) == 1; parPool = parpool('local',no_workers); end

parfor dd = 1:size(date_list_selected,1)    
    fun_pre_LAIClim_daily(dd,date_list_selected,dataFolder,ouputFld, ListShp,maskAll,LCs)    
    
end

delete(parPool);

%% Combining daily data 

disp('Combining daily data')

LAI_all = NaN(size(date_list_selected,1), size(ListShp,2)*3);

for dd = 1:size(date_list_selected,1)
    disp([num2str(dd),'/',num2str(size(date_list_selected,1))])
    
    load([ouputFld,'\DS_',num2str(dd),'.mat'])
    
    LAI_all(dd,:) = DS;    
    
end

%% Calculating monthly LAI and writing files

disp('Calculating monthly LAI and writing files')

load('beta_opt_results_hrs.mat')

for  i = 1:size(ListShp,2)
    saveFolder = ['Inputs\',ListShp{1,i}];
    
    disp([num2str(i),'/',num2str(size(ListShp,2)),'  ', ListShp{1,i}])
    
    LC_layer = LCs(:,:,i);
    LC_layer = repmat(LC_layer,1,1,size(beta,3));
    
    meanbeta_all = [];
    for lctype = 1:3 % 1:tree, 2:pasture, 3:crop
        tempbeta = beta;
        tempbeta(LC_layer~=lctype) = NaN;
        meanbeta = nanmean(tempbeta,1);
        meanbeta = nanmean(meanbeta,2);
        meanbeta = meanbeta(:);
        
        meanbeta_all = [meanbeta_all,meanbeta];
        
    end
    
    meanbeta_all(isnan(meanbeta_all)) = 0;    
    
    Monthly_LAI = [];
    for mm = 1:12
        tempLAI = LAI_all(mm== date_list_selected(:,5), 3*i-2:3*i);
        Monthly_LAI = [Monthly_LAI; mm, nanmean(tempLAI),1,1,1,0.5,0.6,0.5];
        % Zhang et al. (2015) A meta-analysis of the canopy light extinction coefficient in terrestrial ecosystems
        
    end
    
    % Writing CSV file
    Month = Monthly_LAI(:,1);
    Tree_LAI = round(Monthly_LAI(:,2),2); Tree_LAI(isnan(Tree_LAI)) = 0;
    Crop_LAI = round(Monthly_LAI(:,3),2); Crop_LAI(isnan(Crop_LAI)) = 0;
    Pasture_LAI = round(Monthly_LAI(:,4),2); Pasture_LAI(isnan(Pasture_LAI)) = 0;
    Beta_Tree = round(meanbeta_all(:,1),2);
    Beta_crop = round(meanbeta_all(:,3),2);
    Beta_pasture =round(meanbeta_all(:,2),2);
    k_light_tree = round(Monthly_LAI(:,8),2);
    k_light_crop = round(Monthly_LAI(:,9),2);
    k_light_pasture = round(Monthly_LAI(:,10),2);
    
    T = table(Month,Tree_LAI,Crop_LAI,Pasture_LAI,...
        Beta_Tree,Beta_crop,Beta_pasture,...
        k_light_tree,k_light_crop,k_light_pasture);
    
    writetable(T,[saveFolder,'\Monthly_LAI_MODIS.csv'],'Delimiter',',','QuoteStrings',true)
    eval(['type ',[saveFolder,'\Monthly_LAI_MODIS.csv']])
    
end