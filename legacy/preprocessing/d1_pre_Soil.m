clear; close all; clc;
%% Scriped by : Seokhyeon Kim
%% Date : 15-05-2017
%% Matlab version : R2017a
%% Objectives : to prepare soil data

dataFolder = 'F:\01.Original\CSIRO';

Shp = shaperead('HRS_shape\HRS_222_WGS84.shp'); % Shape file of all HRSs
ListShp = {Shp.Station_Nu};

CRC = [matlabroot,'\toolbox\map\mapproj\projdata\epsg_csv\pcs.csv'];
fileID = fopen(CRC,'r');
geoInfo = textscan(fileID, '%q%q%[^\n\r]', 'Delimiter', ',', 'TextType', 'string',  'HeaderLines',1);
fclose(fileID);

refCode = geoInfo{1, 1}('WGS 84'==geoInfo{1, 2});
refCode = str2double(refCode);

%% Preparing soil data
 for projTyp = {'WGS84', 'UTM'}
     
    %     projTyp = projTyp{1, 1};
    
    %     for stnID = {'215002', '215004', '318076','410061','412028'}
    for i = 1:size(ListShp,2)
        
        %     stnID = stnID{1, 1};
        
        disp([num2str(i),'/',num2str(size(ListShp,2)),'  ', ListShp{1,i}])
        
        saveFolder = ['Inputs\',ListShp{1,i}];
        
        if  strcmp(projTyp{1, 1}, 'UTM') == 1
            rx = Shp(i).X(1:end-1);
            ry = Shp(i).Y(1:end-1);
            
            dczone = utmzone(nanmean(ry(:)),nanmean(rx(:)));
            
            file_name = [saveFolder, '\LC_WGS84.tif'];
            Rdem = geotiffinfo(file_name);
            [lon,lat] = pixcenters(Rdem);
            [LON, LAT] = meshgrid(lon, lat);
            [LC, ~] = geotiffread(file_name);
            
            if nanmean(LAT(:)) > 0
                prjName = ['WGS 84 / UTM zone ', dczone(1,1:2), 'N'];
                
            else
                prjName = ['WGS 84 / UTM zone ', dczone(1,1:2), 'S'];
                
            end
            refCode = geoInfo{1, 1}(prjName==geoInfo{1, 2});
            refCode = str2double(refCode);
            
        end
        
        Rdem = geotiffinfo([saveFolder,'\dem_',projTyp{1, 1},'.tif']);
        [x,y] = pixcenters(Rdem);
        [X, Y] = meshgrid(x,y);
        [DEM, Ref] = geotiffread([saveFolder,'\dem_',projTyp{1, 1},'.tif']);
        
        if  strcmp(projTyp{1, 1}, 'UTM') == 1
            mstruct = geotiff2mstruct(Rdem);
            [Y,X] = minvtran(mstruct,X,Y);
            
        end
        
        % Clay
        files = dir([dataFolder,'\*CLY*.tif']);
        for j = 1:size(files,1)
            SoilfileName = [files(j).folder,'\',files(j).name];
            Soil = geotiffinterp(SoilfileName, X, Y, 'nearest');
            Soil(isnan(DEM)) = NaN;
            SoilfileName = ['CLY_', files(j).name(1,9:11)];
            
            try
                geotiffwrite([saveFolder,'\',SoilfileName,'_',projTyp{1, 1},'.tif'], Soil, Ref,'CoordRefSysCode', refCode)
                
            catch
                geotiffwrite([saveFolder,'\',SoilfileName,'_',projTyp{1, 1},'.tif'], Soil, Ref,'CoordRefSysCode', refCode,'TiffType','bigtiff')
                
            end
            
        end
        
        % Sand
        files = dir([dataFolder,'\*SND*.tif']);
        for j = 1:size(files,1)
            SoilfileName = [files(j).folder,'\',files(j).name];
            Soil = geotiffinterp(SoilfileName, X, Y, 'nearest');
            Soil(isnan(DEM)) = NaN;
            SoilfileName = ['SND_', files(j).name(1,9:11)];
            
            try
                geotiffwrite([saveFolder,'\',SoilfileName,'_',projTyp{1, 1},'.tif'], Soil, Ref,'CoordRefSysCode', refCode)
                
            catch
                geotiffwrite([saveFolder,'\',SoilfileName,'_',projTyp{1, 1},'.tif'], Soil, Ref,'CoordRefSysCode', refCode,'TiffType','bigtiff')
                
            end
            
        end
        
        
        % Soil Organic Carbon
        files = dir([dataFolder,'\*SOC*.tif']);
        for j = 1:size(files,1)
            SoilfileName = [files(j).folder,'\',files(j).name];
            Soil = geotiffinterp(SoilfileName, X, Y, 'nearest');
            Soil(isnan(DEM)) = NaN;
            SoilfileName = ['SOC_', files(j).name(1,9:11)];
            
            try
                geotiffwrite([saveFolder,'\',SoilfileName,'_',projTyp{1, 1},'.tif'], Soil, Ref,'CoordRefSysCode', refCode)
                
            catch
                geotiffwrite([saveFolder,'\',SoilfileName,'_',projTyp{1, 1},'.tif'], Soil, Ref,'CoordRefSysCode', refCode,'TiffType','bigtiff')
                
            end
            
        end
        
        % Depth
        files = dir([dataFolder,'\*DES*.tif']);
        for j = 1:size(files,1)
            SoilfileName = [files(j).folder,'\',files(j).name];
            Soil = geotiffinterp(SoilfileName, X, Y, 'nearest');
            Soil(isnan(DEM)) = NaN;
            SoilfileName = ['DES_', files(j).name(1,9:11)];
            
            try
                geotiffwrite([saveFolder,'\',SoilfileName,'_',projTyp{1, 1},'.tif'], Soil, Ref,'CoordRefSysCode', refCode)
                
            catch
                geotiffwrite([saveFolder,'\',SoilfileName,'_',projTyp{1, 1},'.tif'], Soil, Ref,'CoordRefSysCode', refCode,'TiffType','bigtiff')
                
            end
            
        end
    end
    
    
    %     for stnID = {'215002', '215004', '318076','410061','412028'}
    for i = 1:size(ListShp,2)
        
        %     stnID = stnID{1, 1};
        
        disp([num2str(i),'/',num2str(size(ListShp,2)),'  ', ListShp{1,i}])
        
        saveFolder = ['Inputs\',ListShp{1,i}];
        
        if  strcmp(projTyp{1, 1}, 'UTM') == 1
            rx = Shp(i).X(1:end-1);
            ry = Shp(i).Y(1:end-1);
            
            dczone = utmzone(nanmean(ry(:)),nanmean(rx(:)));
            
            file_name = [saveFolder, '\LC_WGS84.tif'];
            Rdem = geotiffinfo(file_name);
            [lon,lat] = pixcenters(Rdem);
            [LON, LAT] = meshgrid(lon, lat);
            [LC, ~] = geotiffread(file_name);
            
            if nanmean(LAT(:)) > 0
                prjName = ['WGS 84 / UTM zone ', dczone(1,1:2), 'N'];
                
            else
                prjName = ['WGS 84 / UTM zone ', dczone(1,1:2), 'S'];
                
            end
            refCode = geoInfo{1, 1}(prjName==geoInfo{1, 2});
            refCode = str2double(refCode);
            
        end
        
        % Clay
        [DS1, R] = geotiffread([saveFolder,'\','CLY_005_',projTyp{1, 1},'.tif']); DS1(DS1==-9999) = NaN;
        delete([saveFolder,'\','CLY_005_',projTyp{1, 1},'.tif'])
        [DS2, ~] = geotiffread([saveFolder,'\','CLY_015_',projTyp{1, 1},'.tif']); DS2(DS2==-9999) = NaN;
        delete([saveFolder,'\','CLY_015_',projTyp{1, 1},'.tif'])
        [DS3, ~] = geotiffread([saveFolder,'\','CLY_030_',projTyp{1, 1},'.tif']); DS3(DS3==-9999) = NaN;
        delete([saveFolder,'\','CLY_030_',projTyp{1, 1},'.tif'])
        
        DS = NaN(size(DS1,1),size(DS1,2),3);
        DS(:,:,1) = DS1; DS(:,:,2) = DS2; DS(:,:,3) = DS3;
        DS = nanmean(DS,3);
        
        try
            geotiffwrite([saveFolder,'\','Clay_1_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode)
            
        catch
            geotiffwrite([saveFolder,'\','Clay_1_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode,'TiffType','bigtiff')
            
        end
        
        clear DS DS1 DS2 DS3 R
        
        [DS, R] = geotiffread([saveFolder,'\','CLY_060_',projTyp{1, 1},'.tif']); DS(DS==-9999) = NaN;
        delete([saveFolder,'\','CLY_060_',projTyp{1, 1},'.tif'])
        
        try
            geotiffwrite([saveFolder,'\','Clay_2_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode)
            
        catch
            geotiffwrite([saveFolder,'\','Clay_2_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode,'TiffType','bigtiff')
            
        end
        
        [DS, R] = geotiffread([saveFolder,'\','CLY_100_',projTyp{1, 1},'.tif']); DS(DS==-9999) = NaN;
        delete([saveFolder,'\','CLY_100_',projTyp{1, 1},'.tif'])
        
        try
            geotiffwrite([saveFolder,'\','Clay_3_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode)
            
        catch
            geotiffwrite([saveFolder,'\','Clay_3_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode,'TiffType','bigtiff')
            
        end
        
        [DS, R] = geotiffread([saveFolder,'\','CLY_200_',projTyp{1, 1},'.tif']); DS(DS==-9999) = NaN;
        delete([saveFolder,'\','CLY_200_',projTyp{1, 1},'.tif'])
        
        try
            geotiffwrite([saveFolder,'\','Clay_4_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode)
            
        catch
            geotiffwrite([saveFolder,'\','Clay_4_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode,'TiffType','bigtiff')
            
        end
        
        % Sand
        [DS1, R] = geotiffread([saveFolder,'\','SND_005_',projTyp{1, 1},'.tif']); DS1(DS1==-9999) = NaN;
        delete([saveFolder,'\','SND_005_',projTyp{1, 1},'.tif'])
        [DS2, ~] = geotiffread([saveFolder,'\','SND_015_',projTyp{1, 1},'.tif']); DS2(DS2==-9999) = NaN;
        delete([saveFolder,'\','SND_015_',projTyp{1, 1},'.tif'])
        [DS3, ~] = geotiffread([saveFolder,'\','SND_030_',projTyp{1, 1},'.tif']); DS3(DS3==-9999) = NaN;
        delete([saveFolder,'\','SND_030_',projTyp{1, 1},'.tif'])
        
        DS = NaN(size(DS1,1),size(DS1,2),3);
        DS(:,:,1) = DS1; DS(:,:,2) = DS2; DS(:,:,3) = DS3;
        DS = nanmean(DS,3);
                
        try
            geotiffwrite([saveFolder,'\','Sand_1_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode)
            
        catch
            geotiffwrite([saveFolder,'\','Sand_1_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode,'TiffType','bigtiff')
            
        end
        
        clear DS DS1 DS2 DS3 R
        
        [DS, R] = geotiffread([saveFolder,'\','SND_060_',projTyp{1, 1},'.tif']); DS(DS==-9999) = NaN;
        delete([saveFolder,'\','SND_060_',projTyp{1, 1},'.tif'])
                        
        try
            geotiffwrite([saveFolder,'\','Sand_2_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode)
            
        catch
            geotiffwrite([saveFolder,'\','Sand_2_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode,'TiffType','bigtiff')
            
        end
        
        [DS, R] = geotiffread([saveFolder,'\','SND_100_',projTyp{1, 1},'.tif']); DS(DS==-9999) = NaN;
        delete([saveFolder,'\','SND_100_',projTyp{1, 1},'.tif'])
                        
        try
            geotiffwrite([saveFolder,'\','Sand_3_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode)
            
        catch
            geotiffwrite([saveFolder,'\','Sand_3_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode,'TiffType','bigtiff')
            
        end
        
        [DS, R] = geotiffread([saveFolder,'\','SND_200_',projTyp{1, 1},'.tif']); DS(DS==-9999) = NaN;
        delete([saveFolder,'\','SND_200_',projTyp{1, 1},'.tif'])
                        
        try
            geotiffwrite([saveFolder,'\','Sand_4_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode)
            
        catch
            geotiffwrite([saveFolder,'\','Sand_4_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode,'TiffType','bigtiff')
            
        end
        
        % Soil Organic Carbon
        [DS1, R] = geotiffread([saveFolder,'\','SOC_005_',projTyp{1, 1},'.tif']); DS1(DS1==-9999) = NaN;
        delete([saveFolder,'\','SOC_005_',projTyp{1, 1},'.tif'])
        [DS2, ~] = geotiffread([saveFolder,'\','SOC_015_',projTyp{1, 1},'.tif']); DS2(DS2==-9999) = NaN;
        delete([saveFolder,'\','SOC_015_',projTyp{1, 1},'.tif'])
        [DS3, ~] = geotiffread([saveFolder,'\','SOC_030_',projTyp{1, 1},'.tif']); DS3(DS3==-9999) = NaN;
        delete([saveFolder,'\','SOC_030_',projTyp{1, 1},'.tif'])
        
        DS = NaN(size(DS1,1),size(DS1,2),3);
        DS(:,:,1) = DS1; DS(:,:,2) = DS2; DS(:,:,3) = DS3;
        DS = nanmean(DS,3);
                                
        try
            geotiffwrite([saveFolder,'\','SOC_1_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode)
            
        catch
            geotiffwrite([saveFolder,'\','SOC_1_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode,'TiffType','bigtiff')
            
        end
        
        clear D DS1 DS2 DS3 R
        
        [DS, R] = geotiffread([saveFolder,'\','SOC_060_',projTyp{1, 1},'.tif']); DS(DS==-9999) = NaN;
        delete([saveFolder,'\','SOC_060_',projTyp{1, 1},'.tif'])
        try
            geotiffwrite([saveFolder,'\','SOC_2_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode)
            
        catch
            geotiffwrite([saveFolder,'\','SOC_2_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode,'TiffType','bigtiff')
            
        end
        
        [DS, R] = geotiffread([saveFolder,'\','SOC_100_',projTyp{1, 1},'.tif']); DS(DS==-9999) = NaN;
        delete([saveFolder,'\','SOC_100_',projTyp{1, 1},'.tif'])
        try
            geotiffwrite([saveFolder,'\','SOC_3_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode)
            
        catch
            geotiffwrite([saveFolder,'\','SOC_3_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode,'TiffType','bigtiff')
            
        end
        
        [DS, R] = geotiffread([saveFolder,'\','SOC_200_',projTyp{1, 1},'.tif']); DS(DS==-9999) = NaN;
        delete([saveFolder,'\','SOC_200_',projTyp{1, 1},'.tif'])
        try
            geotiffwrite([saveFolder,'\','SOC_4_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode)
            
        catch
            geotiffwrite([saveFolder,'\','SOC_4_',projTyp{1, 1},'.tif'], DS, R,'CoordRefSysCode',refCode,'TiffType','bigtiff')
            
        end
        
    end
    
end