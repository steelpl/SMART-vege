clear; close all; clc;
%% Scriped by : Seokhyeon Kim
%% Date : 15-05-2017
%% Matlab version : R2017a
%% Objectives : to generate outlet shape file with UTM projection

THR = 330;
fileName = 'dem_UTM';

Shp = shaperead('HRS_shape\HRS_222_WGS84.shp'); % Shape file of all HRSs
ListShp = {Shp.Station_Nu};

np_Path1 =  '"C:\Program Files\Microsoft MPI\Bin\'; % specify where Microsoft MPI is installed in your computer
np_Path = [np_Path1, '"mpiexec -n', ' ', num2str(20), ' '];

% for stnID = {'212209','215002', '215004', '318076','410061','412028'}
for i = 57%1:size(ListShp,2)
    
%     stnID = stnID{1, 1};
    
    inputFolder = ['Inputs\', ListShp{1,i}];
    
    outputFloder = ['temp_',ListShp{1,i}];
    if exist(outputFloder, 'dir') == 0;  mkdir(outputFloder); end
    outputPath = strcat(outputFloder, '\');
    
    inputFile = [inputFolder, '\', fileName,'.tif'];
    copyfile(inputFile, [outputPath, fileName, '.tif'])
    
    Stn_lat = Shp(i).Latitude;
    Stn_lon = Shp(i).Longitude;
    
    %     Idx = strncmp(stnID, ListShp,size(stnID,2));
    %     Idx = find(Idx == 1);
    %     Stn_lat = Shp(Idx).Latitude;
    %     Stn_lon = Shp(Idx).Longitude;
    
    %     fileID = fopen(['Flowrate_data/',stnID,'.csv'],'r');
    %     Details = textscan(fileID, '%*s %s  ',4,'Delimiter', ',','MultipleDelimsAsOne',1);
    %     Stn_lat = str2double(Details{1, 1}{3, 1});
    %     Stn_lon = str2double(Details{1, 1}{4, 1});
    %     fclose(fileID);
    
    dczone = utmzone(nanmean(Stn_lat),nanmean(Stn_lon)); % to find the UTM znoe where the catchment is
    
    utmstruct = defaultm('utm');
    utmstruct.zone = dczone;
    utmstruct.geoid = wgs84Ellipsoid;
    utmstruct = defaultm(utmstruct);
    
    [Stn_x, Stn_y] = mfwdtran(utmstruct,Stn_lat, Stn_lon);
    p = mappoint(Stn_x, Stn_y);   
    shapewrite(p, [outputPath, 'pts_raw.shp']); % initial writing of the shape file   
    
    PitFilCmd = [np_Path , 'PitRemove', ' ', '-z', ' ', outputPath, fileName, '.tif', ' ', '-fel', ' ', outputPath,fileName,'fel.tif'];
    system(PitFilCmd)
    
    flowDirCmd = [np_Path, 'D8Flowdir', ' ', '-p',' ', outputPath,fileName,'p.tif',' ', '-sd8',' ', outputPath,fileName,'sd8.tif',' ','-fel',' ', outputPath,fileName,'fel.tif'];
    system(flowDirCmd)
    
    D8AreaCmd = [np_Path, 'AreaD8', ' ', '-p',' ', outputPath,fileName,'p.tif',' ', '-ad8',' ', outputPath,fileName,'ad8.tif', ' ', '-nc'];
    system(D8AreaCmd)
    
    StrdefCmd = [np_Path,'Threshold',' ', '-ssa',' ', outputPath,fileName,'ad8.tif',' ','-src',' ',outputPath,fileName,'src.tif',' ','-thresh',' ', num2str(THR)];
    system(StrdefCmd)
    
    mvOutletCmd = [np_Path,'MoveOutletsToStreams',' ', '-p',' ', outputPath,fileName,'p.tif',' ','-src',' ',outputPath,fileName,'src.tif',...
        ' ','-o',' ', outputPath,'pts_raw.shp',' ','-om',' ', inputFolder,'\','pts_UTM.shp'];
    system(mvOutletCmd)
    
    %     fill_Sinks_WL(outputPath,fileName);
    %
    %     DEMfs = GRIDobj([outputPath,fileName,'fel.tif']);
    %     FD = FLOWobj(DEMfs); % flow direction
    %     A  = flowacc(FD);
    %
    %     SObj = STREAMobj(FD, A>THR);
    %
    %     [~,~,~,~,MP] = snap2stream(SObj,Stn_x, Stn_y);
    %     p = mappoint(MP.X, MP.Y);
    %     shapewrite(p, [inputFolder, '\pts_UTM1.shp']);
    
    eval (['delete ','temp_',ListShp{1,i},'\*.*'])
    eval (['rmdir ','temp_',ListShp{1,i}])
    
end