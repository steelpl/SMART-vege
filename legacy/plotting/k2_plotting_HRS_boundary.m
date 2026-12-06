clear; close all; clc;

%% Loading LC data

RLC = geotiffinfo('MODIS_LC_2012.tif');
[x,y] = pixcenters(RLC);
[X, Y] = meshgrid(x,y);

[LCmodis, R] = geotiffread('MODIS_LC_2012.tif');

A = 1:5; % 1 : Forest
B = 6:7; % 2 : Shrublands
C = 8:9; % 3 : Woodlands
D = 10; % 4 : Grasslands
E = [12,14]; %5: Croplands
F = [13,16]; %6: Unvegetated
G = [11,15,17]; % NaN

LCmodis(ismember(LCmodis, A)) = 101;
LCmodis(ismember(LCmodis, B)) = 102;
LCmodis(ismember(LCmodis, C)) = 103;
LCmodis(ismember(LCmodis, D)) = 104;
LCmodis(ismember(LCmodis, E)) = 105;
LCmodis(ismember(LCmodis, F)) = 106;
LCmodis(ismember(LCmodis, G)) = 107;

LCmodis = LCmodis - 100;

LCmodis = single(LCmodis); LCmodis(LCmodis==7 | LCmodis==-100) = NaN;

%% Loading Climate data

CC_Aus = geotiffinterp('wcs_25.tiff', X, Y, 'nearest');
CC_Aus(CC_Aus==0) = NaN;

A = 1:3; % 1 : tropical
B = 4:7; % 2 : arid
C = 8:16; % 3 : temperate
D = 17:28; % 4 : cold
E = 29:30;% 5 : polar

CC_Aus(ismember(CC_Aus, A)) = 101; CC_Aus(ismember(CC_Aus, B)) = 102;
CC_Aus(ismember(CC_Aus, C)) = 103; CC_Aus(ismember(CC_Aus, D)) = 104;
CC_Aus(ismember(CC_Aus, E)) = 105;

CC_Aus = CC_Aus - 100;

%% CZ map with stn location

latlim=[min(Y(:)), max(Y(:))]; lonlim=[min(X(:)), max(X(:))]; % you can change this latlim and lonlim to define the window you want to show
coast=load('coast');
load worldlo

% load('HRS_data.mat'); % Loading observations over HRSs
Shp = shaperead('HRS_shape\HRS_222_WGS84.shp'); % Shape file of all HRSs
ListShp = {Shp.Station_Nu};

stnIDs = {'212209', '215004', '216004', '218001','318076','405238', '408202','410061','410734','613146'};

selIdx = [1,2,5,9,6,8];

% close all
figure('units','normalized','outerposition',[0 0 1 1]);

%===========================

axesm('MapProjection','eqdcylin',...
    'MapLatLimit',latlim,'MapLonLimit',lonlim,...
    'MLineLocation',10, 'PLineLocation',10,...
    'MLabelParallel','south','Grid','on')

hold on

mapData = LCmodis;
% mapData(isnan(mapData)) = 0.9999;
pcolorm(Y,X,mapData);
framem('FEdgeColor','black','FLineWidth',1)
mlabel('MLabelLocation',10,'FontSize',8,'MLabelRound',-2,'MLabelParallel','south')
plabel('PLabelLocation',10,'FontSize',8,'MLabelRound',-2,'MLabelParallel','south')
axis off
axis tight

h = displaym(POline(2)); % coastline only
set(h,'color','k')

hold off

caxis([1,7])
cr=cbrewer('qual', 'Set1', 6);
colormap(gca, cr)

set(gca,'fontsize',15);
set(findall(gcf,'type','text'),'fontSize',15);

%===========================

% saveas(gcf,'map_LC','tif');

%% CZ map with stn location

% close all
figure('units','normalized','outerposition',[0 0 1 1]);

%===========================

axesm('MapProjection','eqdcylin',...
    'MapLatLimit',latlim,'MapLonLimit',lonlim,...
    'MLineLocation',10, 'PLineLocation',10,...
    'MLabelParallel','south','Grid','on')

hold on

mapData = CC_Aus;

pcolorm(Y,X,mapData);
framem('FEdgeColor','black','FLineWidth',1)
mlabel('MLabelLocation',10,'FontSize',8,'MLabelRound',-2,'MLabelParallel','south')
plabel('PLabelLocation',10,'FontSize',8,'MLabelRound',-2,'MLabelParallel','south')
axis off
axis tight

scaleruler('units','km')
setm(handlem('scaleruler1'), ...           
    'MajorTick', 0:500:1000,...        
    'MinorTick', 0:250:250, ...    
    'MajorTickLength', 50);

set(gca,'fontsize',15);
set(findall(gcf,'type','text'),'fontSize',15);

h = displaym(POline(2)); % coastline only
set(h,'color','k')

msize = 15; lw = 1;

kk = 1;
for i=selIdx%1:size(stnIDs,2)
    
    stnID = stnIDs{1, i};
    
    Idx = strncmp(stnID, ListShp,size(stnID,2));
    Idx = find(Idx == 1);
    rx = Shp(Idx).X(1:end-1);
    ry = Shp(Idx).Y(1:end-1);
    
    tempMask = inpolygon(X,Y,rx,ry);
    tempMask = double(tempMask);
    if sum(tempMask(:)) == 0
        stn_lon = nanmean(rx);
        [~, stn_col] = min(abs(lon - stn_lon));
        
        stn_lat = nanmean(ry);
        [~, stn_row] = min(abs(lat - stn_lat));
        
        tempMask(stn_row, stn_col) = 1;
        
    end
    
    plotm(ry, rx,'r-','LineWidth',lw);
    
    %     plotm(Dataset_all{Idx, 3}, Dataset_all{Idx, 4},...
    %         'r+','MarkerSize', msize,'LineWidth',lw);
    
    %     plotm(Dataset_all{Idx, 3}, Dataset_all{Idx, 4},...
    %         'ko','MarkerSize', msize,'LineWidth',lw);
    
    %     textm(Dataset_all{Idx, 3}+0.1, Dataset_all{Idx, 4}+0.1,num2str(kk), 'FontSize',msize*2,'Color','r');
    
    kk = kk+1;
    
end

hold off

%===========================

% saveas(gcf,'map_CZ_locations','tif');