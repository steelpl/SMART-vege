clear; close all; clc;
%% Scriped by : Seokhyeon Kim
%% Date : 15-05-2017
%% Matlab version : R2017a
%% Objectives : to project DEM

%% UTM projection

CRC = [matlabroot,'\toolbox\map\mapproj\projdata\epsg_csv\pcs.csv'];
fileID = fopen(CRC,'r');
geoInfo = textscan(fileID, '%q%q%[^\n\r]', 'Delimiter', ',', 'TextType', 'string',  'HeaderLines',1);
fclose(fileID);

Shp = shaperead('HRS_shape\HRS_222_WGS84.shp'); % Shape file of all HRSs
ListShp = {Shp.Station_Nu};

% for stnID = {'215002', '215004', '318076','410061','412028'}
for i = 208%212:size(ListShp,2)
    
    %     stnID = stnID{1, 1};
    
    disp([num2str(i),'/',num2str(size(ListShp,2)),'  ', ListShp{1,i}])
    
    saveFolder = ['Inputs\',ListShp{1,i}];   
    
    rx = Shp(i).X(1:end-1);
    ry = Shp(i).Y(1:end-1);
    
%     Idx = strncmp(stnID, ListShp,size(stnID,2));
%     Idx = find(Idx == 1);
%     rx = Shp(Idx).X(1:end-1);
%     ry = Shp(Idx).Y(1:end-1);
    
    dczone = utmzone(nanmean(ry(:)),nanmean(rx(:)));        
    
    file_name = [pwd, '\ET_dry.tif'];
    Rdem = geotiffinfo(file_name);
    [lon,lat] = pixcenters(Rdem);    
    [LON, LAT] = meshgrid(lon, lat);
    [Var, ~] = geotiffread(file_name);    
    
    if nanmean(LAT(:)) > 0
        prjName = ['WGS 84 / UTM zone ', dczone(1,1:2), 'N'];
        
    else
        prjName = ['WGS 84 / UTM zone ', dczone(1,1:2), 'S'];
        
    end
    refCode = geoInfo{1, 1}(prjName==geoInfo{1, 2});
    refCode = str2double(refCode);
    
    utmstruct = defaultm('utm');
    utmstruct.zone = dczone;
    utmstruct.geoid = wgs84Ellipsoid;
    utmstruct = defaultm(utmstruct);
    
    [rx1,ry1] = mfwdtran(utmstruct,ry(:),rx(:)); 
    
    [X,Y] = mfwdtran(utmstruct,LAT(:),LON(:));
    X = reshape(X, size(LON));
    Y = reshape(Y, size(LAT));    
    
    Rdem = geotiffinfo([saveFolder,'\','dem_UTM.tif']);
    [x,y] = pixcenters(Rdem);
    [tempX, tempY] = meshgrid(x,y);
    [~,R] = geotiffread([saveFolder,'\','dem_UTM.tif']);
        
    Var_prj = griddata(X,Y,double(Var),tempX,tempY,'nearest');
                
    file_name = [pwd, '\ET_dry_UTM.tif'];
    geotiffwrite(file_name, Var_prj, R,'CoordRefSysCode',refCode)       
    
end