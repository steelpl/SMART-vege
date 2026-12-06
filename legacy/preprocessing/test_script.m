clear; clc

i = 21; 
% 'HENRY @ NEWTON BOYD' (204034)

THR = 600;
fileName = 'dem_WGS84';

Shp = shaperead('HRS_shape\HRS_222_WGS84.shp'); % Shape file of all HRSs
ListShp = {Shp.Station_Nu};

stnName = Shp(i).Station_Nu
outputPath = ['D:\01.Research\2017\01.SMART\Inputs\',stnName,'\'];

stnLat =  Shp(i).Latitude; % to be input manually
stnLon =  Shp(i).Longitude; % to be input manually

%% catchment delineation

[~,R] = geotiffread([outputPath,'\',fileName,'.tif']);

DEM = GRIDobj([outputPath,'\',fileName,'.tif']);
DEMfs = fillsinks(DEM);
geotiffwrite([outputPath,fileName,'fel.tif'], DEMfs.Z, R); % writing sink-filled DEM as *.fel.tif for further use

FD = FLOWobj(DEMfs); % flow direction
A = flowacc(FD); % flow accumulation number

SObj = STREAMobj(FD, A>THR);
[~,~,~,~,MP] = snap2stream(SObj,stnLon, stnLat); % snapping station coordinates to the stream line

stnLat =  MP.Y; stnLon =  MP.X; % snapped coordinates
DB = drainagebasins(FD,stnLon,stnLat); % catchment: 1; non-catchment: 0

imagesc(DB.Z) % you should check if the catchment boundary is properly delineanted by looking at this plot. 
% If the delineanted region is too small or not reasonable, it means that
% the threshold is too small by which too many branches were regarded as
% streams. The snapped point would on one of the branches which is not the
% actual stream line on the site. Here, you need to insert a step asking if
% a user can go to next step. If the user says no, it should let the user
% re-input the THR with a higher value by showing message "Please insert a
% higher threshold value for the delineantion" For example, for this
% example station (204034), the delineantion with THR 330 does not work but
% work with 600. Test this and see how they are different.

%% Extracting boundary coordinates

I = geotiffinfo([outputPath,fileName,'fel.tif']);
[lon,lat]=pixcenters(I);

[LON, LAT] = meshgrid(lon,lat);

data = geotiffread([outputPath,'\',fileName,'fel.tif']);
data(DB.Z==0) = nan;

imagesc(data)

mtx = [LON(:), LAT(:), data(:)];

[rr,~] = find(isnan(mtx));
mtx(rr,:) = [];
mtx = double(mtx);

k = boundary(mtx(:,1),mtx(:,2));
X = mtx(k,1); Y = mtx(k,2); % >these are X and Y in the shape file. Save these results as text file or so for using in next steps

scatter(X,Y)