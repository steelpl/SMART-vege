clear; close all; clc;
%% Scriped by : Seokhyeon Kim
%% Date : 15-05-2017
%% Matlab version : R2017a
%% Objectives : to project CZ

%% UTM projection

gridSize = 30; %'meter'

CRC = [matlabroot,'\toolbox\map\mapproj\projdata\epsg_csv\pcs.csv'];
fileID = fopen(CRC,'r');
geoInfo = textscan(fileID, '%q%q%[^\n\r]', 'Delimiter', ',', 'TextType', 'string',  'HeaderLines',1);
fclose(fileID);

Shp = shaperead('HRS_shape\HRS_222_WGS84.shp'); % Shape file of all HRSs
ListShp = {Shp.Station_Nu};

% for stnID = {'215002', '215004', '318076','410061','412028'}
for i = 1:size(ListShp,2)
    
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
    
    file_name = [saveFolder, '\CZ_WGS84.tif'];
    Rdem = geotiffinfo(file_name);
    [lon,lat] = pixcenters(Rdem);    
    [LON, LAT] = meshgrid(lon, lat);
    [CZ, ~] = geotiffread(file_name);    
    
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
    
    maxX = max(X(:)); minX = min(X(:));
    maxY = max(Y(:)); minY = min(Y(:));
    
    [tempX,tempY] = meshgrid(minX:gridSize:maxX, minY:gridSize:maxY);
    tempY = flipud(tempY);
    
    CZ_prj = griddata(X,Y,double(CZ),tempX,tempY,'nearest');
        
    % Finding maximum rectangle
    im = imbinarize(CZ_prj);
    im = 1-im;
    [rows,cols] = size(im);    
    
    ULrow = 1;       %// upper-left row        (param #1)
    ULcol = 1;       %// upper-left column     (param #2)
    BRrow = rows;    %// bottom-right row      (param #3)
    BRcol = cols;    %// bottom-right column   (param #4)
    
    parameters = 1:4;   %// parameters left to be updated
    pidx = 0;           %// index of parameter currently being updated    
    
    while ~isempty(parameters)%// update until all parameters reach bounds
        
        %// 1. update parameter number
        pidx = pidx+1;
        pidx = mod( pidx-1, length(parameters) ) + 1;
        p = parameters(pidx);   %// current parameter number
        
        %// 2. update current parameter
        if p==1; ULrow = ULrow+1; end
        if p==2; ULcol = ULcol+1; end
        if p==3; BRrow = BRrow-1; end
        if p==4; BRcol = BRcol-1; end
        
        %// 3. grab newest part of region (row or column)
        if p==1; region = im(ULrow,ULcol:BRcol); end
        if p==2; region = im(ULrow:BRrow,ULcol); end
        if p==3; region = im(BRrow,ULcol:BRcol); end
        if p==4; region = im(ULrow:BRrow,BRcol); end
        
        %// 4. if the new region has only zeros, stop shrinking the current parameter
        if isempty(find(region,1))
            parameters(pidx) = [];
        end
        
    end
    
    
    params = [ULrow ULcol BRrow BRcol];
    %     area = (BRrow-ULrow)*(BRcol-ULcol);
    
    CZ_prj1 = CZ_prj(ULrow:BRrow, ULcol:BRcol);
    tempX1 = tempX(ULrow:BRrow, ULcol:BRcol);
    tempY1 = tempY(ULrow:BRrow, ULcol:BRcol);    
        
    R = maprefcells();    
    R.CellExtentInWorldX = gridSize;
    R.CellExtentInWorldY = gridSize;
    R.XWorldLimits  = [tempX1(1,1)-gridSize/2, tempX1(1,end)+gridSize/2];
    R.YWorldLimits  = [tempY1(end,1)-gridSize/2, tempY1(1,1)+gridSize/2];
    R.RasterSize = [size(CZ_prj1,1) size(CZ_prj1,2)];    
    R.ColumnsStartFrom = 'north';      
        
    geotiffwrite('tempCZ', CZ_prj1, R,'CoordRefSysCode',refCode)       
    
    Rtemp = geotiffinfo([saveFolder, '\dem_UTM.tif']);
    [DEM,R] = geotiffread([saveFolder, '\dem_UTM.tif']);
    [x,y] = pixcenters(Rtemp);
    [X, Y] = meshgrid(x, y);
    
    %     tic
    CZ_prj = geotiffinterp('tempCZ.tif', X, Y, 'nearest');
    %     toc
    
    CZ_prj(isnan(DEM)) = NaN;
    
    file_name = [saveFolder, '\CZ_UTM.tif'];
    geotiffwrite(file_name, CZ_prj, R,'CoordRefSysCode',refCode)
    
end