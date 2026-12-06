clear; close all; clc;
%% Scriped by : Seokhyeon Kim
%% Date : 15-05-2017
%% Matlab version : R2017a
%% Objectives : to clip DEM


%% Clipping DEM with WGS84 projection

no_workers = 3; % Number of workers

dataFolder = 'F:\01.Original\DEM_GIS';

R_AUS = geotiffinfo([dataFolder,'\DEM_AUS_1s1.tif']);
[lon_dem,lat_dem] = pixcenters(R_AUS);

[DEM, ~] = geotiffread([dataFolder,'\DEM_AUS_1s1.tif']);

Shp = shaperead('HRS_shape\HRS_222_WGS84.shp'); % Shape file of all HRSs
ListShp = {Shp.Station_Nu};

CRC = [matlabroot,'\toolbox\map\mapproj\projdata\epsg_csv\pcs.csv'];
fileID = fopen(CRC,'r');
geoInfo = textscan(fileID, '%q%q%[^\n\r]', 'Delimiter', ',', 'TextType', 'string',  'HeaderLines',1);
fclose(fileID);

refCode = geoInfo{1, 1}('WGS 84'==geoInfo{1, 2});
refCode = str2double(refCode);

% parPool = gcp('nocreate');
% if isempty(parPool) == 1; parPool = parpool('local',no_workers); end

% for stnID = {'212209', '215002', '215004', '318076','410061','412028'}
for i = 1:size(ListShp,2)
        
    %     stnID = stnID{1, 1};
    
    saveFolder = ['Inputs\', ListShp{1,i}];
    if exist(saveFolder, 'dir') == 0; mkdir(saveFolder); end    
    
    rx = Shp(i).X(1:end-1);
    ry = Shp(i).Y(1:end-1);
    
    %     Idx = strncmp(stnID, ListShp,size(stnID,2));
    %     Idx = find(Idx == 1);
    %     rx = Shp(Idx).X(1:end-1);
    %     ry = Shp(Idx).Y(1:end-1);
    
    maxLAT_dem = max(ry(:))+0.05; minLAT_dem = min(ry(:))-0.05;
    maxLON_dem = max(rx(:))+0.05;minLON_dem = min(rx(:))-0.05;
    
    [~, rowStart] = min(abs(maxLAT_dem-lat_dem));
    [~, rowEnd] = min(abs(minLAT_dem-lat_dem));
    
    [~, colStart] = min(abs(minLON_dem-lon_dem));
    [~, colEnd] = min(abs(maxLON_dem-lon_dem));
    
    DEM_Clip = DEM(rowStart:rowEnd, colStart:colEnd);
    
    a = lat_dem(1, rowEnd); b = lat_dem(1, rowStart); % Latitude - low to high
    c = lon_dem(1, colStart); d = lon_dem(1, colEnd); % Longitude - left to right
    
    R = georasterref();
    R.RasterSize = [size(DEM_Clip,1) size(DEM_Clip,2)];
    R.ColumnsStartFrom  = 'north';
    
    R.LatitudeLimits  = [a,b];
    R.LongitudeLimits  = [c,d];
    
    file_name = [saveFolder, '\dem_WGS84.tif'];
    %     geotiffwrite(file_name, DEM_Clip, R,'GeoKeyDirectoryTag',geoTags)
    geotiffwrite(file_name, DEM_Clip, R,'CoordRefSysCode',refCode)
    
%     R1 = geotiffinfo(file_name);
%     [x,y] = pixcenters(R1);
%     [X,Y] = meshgrid(x,y);
    
    %     MaskShp = inpolygon(X,Y,rx,ry); MaskShp = double(MaskShp);
    %     save(['Boundary\',stnID,'_DEM_WGS84.mat'],'MaskShp','-v7.3')
    
end