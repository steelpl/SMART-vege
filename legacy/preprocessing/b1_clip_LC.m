clear; close all; clc;
%% Scriped by : Seokhyeon Kim
%% Date : 15-05-2017
%% Matlab version : R2017a
%% Objectives : to clip LC


%% Clipping DEM with WGS84 projection

dataFolder = 'F:\01.Original\DLCDV2';
LCfileName = 'DLCD_v2_MODIS_EVI_11_20120101-20131231.tif';

R_AUS = geotiffinfo([dataFolder,'\',LCfileName]);
[LC, ~] = geotiffread([dataFolder,'\',LCfileName]);

Shp = shaperead('HRS_shape\HRS_222_WGS84.shp'); % Shape file of all HRSs
ListShp = {Shp.Station_Nu};

CRC = [matlabroot,'\toolbox\map\mapproj\projdata\epsg_csv\pcs.csv'];
fileID = fopen(CRC,'r');
geoInfo = textscan(fileID, '%q%q%[^\n\r]', 'Delimiter', ',', 'TextType', 'string',  'HeaderLines',1);
fclose(fileID);

refCode = geoInfo{1, 1}('WGS 84'==geoInfo{1, 2});
refCode = str2double(refCode);

% for stnID = {'215002', '215004', '318076','410061','412028'}
for i = 1:size(ListShp,2)
    
    %     stnID = stnID{1, 1};
    
    disp([num2str(i),'/',num2str(size(ListShp,2)),'  ', ListShp{1,i}])
    
    saveFolder = ['Inputs\',ListShp{1,i}];
        
    Rdem = geotiffinfo([saveFolder,'\','dem_WGS84.tif']);
    [x,y] = pixcenters(Rdem);
    [X, Y] = meshgrid(x,y);    
    [DEM, R] = geotiffread([saveFolder,'\','dem_WGS84.tif']);
        
    LC = geotiffinterp([dataFolder,'\',LCfileName], X, Y, 'neraest');
    LC = uint8(LC);
    
    Classes = unique(LC(:));
    Classes(isnan(Classes)) = [];    
    
    A = [24,25,31:34]; % 1 : tree
    B = [6,9,14,15,16,18,19]; % 2 : pasture
    C = [5,7,8,10]; % 3 : crop
    D = [1,3,4,11,35];
    
    LC(ismember(LC, A)) = 101;
    LC(ismember(LC, B)) = 102;
    LC(ismember(LC, C)) = 103;
    LC(ismember(LC, D)) = 104;
    
    LC = LC - 100;
    
    LC = single(LC); LC(LC==4 | LC==0) = NaN;
    LC = fillmissing(LC,'nearest');
    LC(isnan(DEM)) = NaN;
    
    file_name = [saveFolder, '\LC_WGS84.tif'];    
    geotiffwrite(file_name, LC, R,'CoordRefSysCode',refCode)   
    
end