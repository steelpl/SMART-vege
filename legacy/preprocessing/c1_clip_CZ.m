clear; close all; clc;
%% Scriped by : Seokhyeon Kim
%% Date : 15-05-2017
%% Matlab version : R2017a
%% Objectives : to clip CZ


%% Clipping DEM with WGS84 projection

dataFolder = 'F:\01.Original\Climate_Zones';
CZfileName = 'Kpn_Global_Peel_WGS84.tif';

Shp = shaperead('HRS_shape\HRS_222_WGS84.shp'); % Shape file of all HRSs
ListShp = {Shp.Station_Nu};

CRC = [matlabroot,'\toolbox\map\mapproj\projdata\epsg_csv\pcs.csv'];
fileID = fopen(CRC,'r');
geoInfo = textscan(fileID, '%q%q%[^\n\r]', 'Delimiter', ',', 'TextType', 'string',  'HeaderLines',1);
fclose(fileID);

refCode = geoInfo{1, 1}('WGS 84'==geoInfo{1, 2});
refCode = str2double(refCode);

% for stnID = {'215002', '215004', '318076','410061','412028'}
for i = 31%1:size(ListShp,2)
    
    %     stnID = stnID{1, 1};
    
    disp([num2str(i),'/',num2str(size(ListShp,2)),'  ', ListShp{1,i}])
    
    saveFolder = ['Inputs\',ListShp{1,i}];
    
    Rdem = geotiffinfo([saveFolder,'\','dem_WGS84.tif']);
    [x,y] = pixcenters(Rdem);
    [X, Y] = meshgrid(x,y);
    [DEM, R] = geotiffread([saveFolder,'\','dem_WGS84.tif']);
    
    CZ = geotiffinterp([dataFolder,'\',CZfileName], X, Y, 'nearest');
    CZ = uint8(CZ);
    
    CZs = unique(CZ(:));
    CZs(CZs == 0) = [];
    CZs = sortrows(CZs);
    
    for j = 1:size(CZs,1)
        CZ(CZ == CZs(j,1)) = j;
        
    end
    
    CZ(isnan(DEM)) = NaN;
    
    file_name = [saveFolder, '\CZ_WGS84.tif'];
    geotiffwrite(file_name, CZ, R,'CoordRefSysCode',refCode)
    
end