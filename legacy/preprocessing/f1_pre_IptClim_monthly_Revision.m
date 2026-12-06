clear; close all; clc;
%% Scriped by : Seokhyeon Kim
%% Date : 01-06-2017
%% Matlab version : R2017a
%% Objectives : to prepare 'Input_Climate.csv'

%% Initial setting

no_workers = 10; % Number of workers

inputLAI = 'F:\02.Modified\VI\MCD15A2H_AUS_Daily';

fillValue = -9999; scaleFactor = 1000;

load('P_daily_val.mat') % P_daily
load('PET_daily_val.mat') % PET_daily
load('LAI_monthly_val.mat') % LAI_monthly
load('LAI_monthly_hat_val3.mat') % LAI_monthly_hat by the methods

% ouputFld = 'CLI_DS';
% if ~exist(ouputFld, 'dir'); mkdir(ouputFld); end

Shp = shaperead('HRS_shape\HRS_222_WGS84.shp'); % Shape file of all HRSs
ListShp = {Shp.Station_Nu};

date_list = FUN_GenDateList(2000, 2020);
startInd = find(20100101 == date_list(:,1)); endInd = find(20141231 == date_list(:,1));
date_list_selected = date_list(startInd:endInd,:);

line1 = '(1)ClimateZone,(2)Date,(3)T.Max,(4)T.Min,(5)Rain,(6)Evap,(7)Radn,(8)LAI_T,(9)LAI_C,(10)LAI_P,(11)LAI_hat_T,(12)LAI_hat_C,(13)LAI_hat_P';
line2 = '(A/B/C/D),(dd/mm/yyyy),(oC),(oC),(mm),(mm),(MJ/m2),(unitless),(unitless),(unitless),(unitless),(unitless),(unitless)';

%% Preparing mask maps

disp('Preparing mask maps')

folderList = dir([inputLAI,'/*.tif']);
Ref = geotiffinfo([folderList(1).folder,'/',folderList(1).name]);
[lon,lat] = pixcenters(Ref); [LON, LAT] = meshgrid(lon,lat);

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

%% Writing 'Input_Climate.csv'

disp('Writing Input_Climate.csv')

parPool = gcp('nocreate');
if isempty(parPool) == 1; parPool = parpool('local',no_workers); end

stnIDs = {'212209', '215004', '318076','405238', '410061','410734'};
% stnIDs = {'212209', '215004', '216004', '218001','318076','405238', '408202','410061','410734','613146'};
parfor st = 1:size(stnIDs,2)
    % parfor i = 1:size(ListShp,2)
    
    stnID = stnIDs(1,st); % temp    
    i = strncmp(stnID{1, 1}, ListShp,size(stnID{1, 1}, 2)); % temp
    i = find(i == 1); % temp
    
    saveFolder = ['Inputs\',ListShp{1,i}];
    
    %     outFileName = [saveFolder,'\Input_Climate_MODIS.csv'];
    %     if exist(outFileName, 'file') == 0
        
        MaskShp = maskAll(:,:,i);
        
        CZ = geotiffinterp([saveFolder,'\CZ_WGS84.tif'], LON, LAT, 'nearest');
        CZ(MaskShp == 0) = NaN;
        CZs = unique(CZ(:)); CZs(isnan(CZs)) = [];
        
        LC = geotiffinterp([saveFolder,'\LC_MODIS_WGS84.tif'], LON, LAT, 'nearest');
        %         LC = geotiffinterp([saveFolder,'\LC_WGS84.tif'], LON, LAT, 'nearest');
        LC(MaskShp == 0) = NaN;
        
        ds_all = {};
        for CZtype = 1:numel(CZs)
            CZstring = char(CZtype+64);
            
            for j = 1:size(date_list_selected,1)
                
                yyyymmdd = date_list_selected(j,1); % number
                yyyymmddDN = datenum(num2str(yyyymmdd), 'yyyymmdd');                                
                yyyymmdd_str = datestr(yyyymmddDN, 'dd/mm/yyyy');
                yyyymmDN = datenum([num2str(date_list_selected(j,7)),'01'], 'yyyymmdd');                
                disp([num2str(i),'/',num2str(size(ListShp,2)),'  ', ListShp{1,i}, '  ',yyyymmdd_str])
                
                idxDaily = find(yyyymmddDN == DN_daily);
                idxMonthly = find(yyyymmDN == DN_monthly);
                
                Rain = P_daily(:,:,idxDaily);
                Rain = double(Rain); Rain(Rain==fillValue) = NaN;
                Rain = Rain/scaleFactor;
            
                PET = PET_daily(:,:,idxDaily);
                PET = double(PET); PET(PET==fillValue) = NaN;
                PET = PET/scaleFactor;
                
                LAI = LAI_monthly(:,:,idxMonthly);
                LAI = double(LAI); LAI(LAI==fillValue) = NaN;
                LAI = LAI/scaleFactor;
                
                LAIhat = LAI_monthly_hat(:,:,idxMonthly);                
                LAIhat = double(LAIhat); LAIhat(LAIhat==fillValue) = NaN;
                LAIhat = LAIhat/scaleFactor;
                
                % Loding Rain data
                Rain(MaskShp==0) = NaN;
                Rain(CZ ~= CZtype) = NaN;
                Rain = nanmean(Rain(:));
                
                % Loding PET data
                PET(MaskShp==0) = NaN;
                PET(CZ ~= CZtype) = NaN;
                PET = nanmean(PET(:));
                
                % Loding LAI data
                LAI(MaskShp==0) = NaN;
                LAI(CZ ~= CZtype) = NaN;
                
                LAI_T = LAI;
                LAI_T(LC ~= 1) = NaN; % 1: Tree
                LAI_T = nanmean(LAI_T(:));
                if isnan(LAI_T); LAI_T = 0; end
                
                LAI_C = LAI;
                LAI_C(LC ~= 3) = NaN; % 3: Crop
                LAI_C = nanmean(LAI_C(:));
                if isnan(LAI_C); LAI_C = 0; end
                
                LAI_P = LAI;
                LAI_P(LC ~= 2) = NaN; % 2: Pasture
                LAI_P = nanmean(LAI_P(:));
                if isnan(LAI_P); LAI_P = 0; end
                
                % Loding LAIhat data
                LAIhat(MaskShp==0) = NaN;
                LAIhat(CZ ~= CZtype) = NaN;
                
                LAIhat_T = LAIhat;
                LAIhat_T(LC ~= 1) = NaN; % 1: Tree
                LAIhat_T = nanmean(LAIhat_T(:));
                if isnan(LAIhat_T); LAIhat_T = 0; end
                
                LAIhat_C = LAIhat;
                LAIhat_C(LC ~= 3) = NaN; % 3: Crop
                LAIhat_C = nanmean(LAIhat_C(:));
                if isnan(LAIhat_C); LAIhat_C = 0; end
                
                LAIhat_P = LAIhat;
                LAIhat_P(LC ~= 2) = NaN; % 2: Pasture
                LAIhat_P = nanmean(LAIhat_P(:));
                if isnan(LAIhat_P); LAIhat_P = 0; end
                
                ds_all = [ds_all; {CZstring}, {yyyymmdd_str}, NaN, NaN, Rain, PET, NaN,...
                    LAI_T,LAI_C,LAI_P,LAIhat_T,LAIhat_C,LAIhat_P];
                
            end
            
        end
        
        outFileName = [saveFolder,'\Input_Climate_MODIS.csv'];
        fid = fopen(outFileName,'w');
        fprintf (fid, '%s\n%s\n', line1, line2);
        
        for j = 1 : size(ds_all,1)
            fprintf(fid,'%s,%s,%f,%f,%f,%f,%f,%f,%f,%f,%f,%f,%f\n',...
                ds_all{j, 1},ds_all{j, 2},ds_all{j, 3},ds_all{j, 4},ds_all{j, 5},...
                ds_all{j, 6},ds_all{j, 7},ds_all{j, 8},ds_all{j, 9},ds_all{j, 10},ds_all{j, 11},ds_all{j, 12},ds_all{j, 13});
            
        end
        
        fclose(fid) ;
        disp(outFileName)
        %     end
    
end