clear; close all; clc;

fullPath='beta_opt_results_hrs_WRR_1_daily.mat';
m = matfile(fullPath); var_name = whos('-file',fullPath);
eval(['Mopt1 = m.',var_name(1).name,';']);
eval(['Mraw1 = m.',var_name(2).name,';']);
eval(['k1 = m.',var_name(3).name,';']);

fullPath='beta_opt_results_hrs_WRR_2_daily.mat';
m = matfile(fullPath); var_name = whos('-file',fullPath);
eval(['Mopt2 = m.',var_name(1).name,';']);
eval(['Mraw2 = m.',var_name(2).name,';']);
eval(['k2 = m.',var_name(3).name,';']);

fullPath='beta_opt_results_hrs_WRR_3_daily.mat';
m = matfile(fullPath); var_name = whos('-file',fullPath);
eval(['Mopt3 = m.',var_name(1).name,';']);
eval(['Mraw3 = m.',var_name(2).name,';']);
eval(['k3 = m.',var_name(3).name,';']);

fullPath='beta_opt_results_hrs_WRR_4_daily.mat';
m = matfile(fullPath); var_name = whos('-file',fullPath);
eval(['Mopt4 = m.',var_name(1).name,';']);
eval(['Mraw4 = m.',var_name(2).name,';']);
eval(['k4 = m.',var_name(3).name,';']);

clear fullPath m var_name

% validation period
load('LAI_daily_Metric_val0.mat')
load('LAI_daily_Metric_val1.mat')
Rall = NaN(size(R1,1),size(R1,2),4);
RMSEall = NaN(size(R1,1),size(R1,2),4);
Nall = NaN(size(R1,1),size(R1,2),4);
load('LAI_daily_Metric_val2.mat')
load('LAI_daily_Metric_val3.mat')
load('LAI_daily_Metric_val4.mat')

Rall(:,:,1) = R1; RMSEall(:,:,1) = sqrt(MSE1); Nall(:,:,1) = N1;
Rall(:,:,2) = R2; RMSEall(:,:,2) = sqrt(MSE2); Nall(:,:,2) = N2;
Rall(:,:,3) = R3; RMSEall(:,:,3) = sqrt(MSE3); Nall(:,:,3) = N3;
Rall(:,:,4) = R4; RMSEall(:,:,4) = sqrt(MSE4); Nall(:,:,4) = N4;

% [~,maxRidx] = nanmax(Rall,[],3);
% [~,minRMSEidx] = nanmin(RMSEall,[],3);
% 
% maxRidx(isnan(k1) | isnan(k2) | isnan(k3) | isnan(k4)) = NaN;
% minRMSEidx(isnan(k1) | isnan(k2) | isnan(k3) | isnan(k4)) = NaN;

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
F = [13,16]; %6: Barren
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

LCTypes = unique(LCmodis);
LCTypes(isnan(LCTypes)) = [];

totalNoCell = sum(~isnan(LCmodis(:)));
PctForest = round(sum(LCmodis(:) == 1)/totalNoCell*100);
PctShrub = round(sum(LCmodis(:) == 2)/totalNoCell*100);
PctWood = round(sum(LCmodis(:) == 3)/totalNoCell*100);
PctGrass = round(sum(LCmodis(:) == 4)/totalNoCell*100);
PctCrop = round(sum(LCmodis(:) == 5)/totalNoCell*100);
PctUnveg = round(sum(LCmodis(:) == 6)/totalNoCell*100);

%% R data - calibration period

rowSizes = [];
for L = 1:size(LCTypes,1)
        
    temp = Mraw1;
    temp(LCmodis ~=LCTypes(L)) = NaN;
    Rraw_all = temp(:);
    
    [any_nan_row,~] = find(isnan(Rraw_all));
    Rraw_all(any_nan_row, :) = [];
    
    temp = Mopt1;
    temp(LCmodis ~=LCTypes(L)) = NaN;
    Ropt_all1 = temp(:);
    
    [any_nan_row,~] = find(isnan(Ropt_all1));
    Ropt_all1(any_nan_row, :) = [];
    
    temp = Mopt2;
    temp(LCmodis ~=LCTypes(L)) = NaN;
    Ropt_all2 = temp(:);
    
    [any_nan_row,~] = find(isnan(Ropt_all2));
    Ropt_all2(any_nan_row, :) = [];
    
    temp = Mopt3;
    temp(LCmodis ~=LCTypes(L)) = NaN;
    Ropt_all3 = temp(:);
    
    [any_nan_row,~] = find(isnan(Ropt_all3));
    Ropt_all3(any_nan_row, :) = [];
    
    temp = Mopt4;
    temp(LCmodis ~=LCTypes(L)) = NaN;
    Ropt_all4 = temp(:);
    
    [any_nan_row,~] = find(isnan(Ropt_all4));
    Ropt_all4(any_nan_row, :) = [];
    
    rowSize = [size(Rraw_all,1);size(Ropt_all1,1);size(Ropt_all2,1);size(Ropt_all3,1);size(Ropt_all4,1)];
    rowSize = max(rowSize);
    
    tempRLC = NaN(rowSize,5);
    tempRLC(1:size(Rraw_all,1),1) = Rraw_all;
    tempRLC(1:size(Ropt_all1,1),2) = Ropt_all1;
    tempRLC(1:size(Ropt_all2,1),3) = Ropt_all2;
    tempRLC(1:size(Ropt_all3,1),4) = Ropt_all3;
    tempRLC(1:size(Ropt_all4,1),5) = Ropt_all4;    
    
    eval(['RLC',num2str(LCTypes(L)), '= tempRLC;'])
    
    rowSizes = [rowSizes;rowSize];
    
end

noRow = max(rowSizes);

R_all = NaN(noRow,30);
R_all(1:size(RLC1,1),1:5) = RLC1;
R_all(1:size(RLC2,1),6:10) = RLC2;
R_all(1:size(RLC3,1),11:15) = RLC3;
R_all(1:size(RLC4,1),16:20) = RLC4;
R_all(1:size(RLC5,1),21:25) = RLC5;
R_all(1:size(RLC6,1),26:30) = RLC6;

%% R data - validation period

rowSizes = [];
for L = 1:size(LCTypes,1)
    
    temp = R0;
    temp(LCmodis ~=LCTypes(L)) = NaN;
    Rraw_all = temp(:);
    
    [any_nan_row,~] = find(isnan(Rraw_all));
    Rraw_all(any_nan_row, :) = [];
    
    temp = R1;
    temp(LCmodis ~=LCTypes(L)) = NaN;
    Ropt_all1 = temp(:);
    
    [any_nan_row,~] = find(isnan(Ropt_all1));
    Ropt_all1(any_nan_row, :) = [];
    
    temp = R2;
    temp(LCmodis ~=LCTypes(L)) = NaN;
    Ropt_all2 = temp(:);
    
    [any_nan_row,~] = find(isnan(Ropt_all2));
    Ropt_all2(any_nan_row, :) = [];
    
    temp = R3;
    temp(LCmodis ~=LCTypes(L)) = NaN;
    Ropt_all3 = temp(:);
    
    [any_nan_row,~] = find(isnan(Ropt_all3));
    Ropt_all3(any_nan_row, :) = [];
    
    temp = R4;
    temp(LCmodis ~=LCTypes(L)) = NaN;
    Ropt_all4 = temp(:);
    
    [any_nan_row,~] = find(isnan(Ropt_all4));
    Ropt_all4(any_nan_row, :) = [];
    
    rowSize = [size(Rraw_all,1);size(Ropt_all1,1);size(Ropt_all2,1);size(Ropt_all3,1);size(Ropt_all4,1)];
    rowSize = max(rowSize);
    
    tempRLC = NaN(rowSize,5);
    tempRLC(1:size(Rraw_all,1),1) = Rraw_all;
    tempRLC(1:size(Ropt_all1,1),2) = Ropt_all1;
    tempRLC(1:size(Ropt_all2,1),3) = Ropt_all2;
    tempRLC(1:size(Ropt_all3,1),4) = Ropt_all3;
    tempRLC(1:size(Ropt_all4,1),5) = Ropt_all4;
    
    eval(['RLC',num2str(LCTypes(L)), '= tempRLC;'])
    
    rowSizes = [rowSizes;rowSize];
    
end

noRow = max(rowSizes);

R_allval = NaN(noRow,30);
R_allval(1:size(RLC1,1),1:5) = RLC1;
R_allval(1:size(RLC2,1),6:10) = RLC2;
R_allval(1:size(RLC3,1),11:15) = RLC3;
R_allval(1:size(RLC4,1),16:20) = RLC4;
R_allval(1:size(RLC5,1),21:25) = RLC5;
R_allval(1:size(RLC6,1),26:30) = RLC6;

%% MSE data - validation period

rowSizes = [];
for L = 1:size(LCTypes,1)
    
    temp = MSE0;
    temp(LCmodis ~=LCTypes(L)) = NaN;
    MSEopt_all0 = temp(:);
    
    [any_nan_row,~] = find(isnan(MSEopt_all0));
    MSEopt_all0(any_nan_row, :) = [];
        
    temp = MSE1;
    temp(LCmodis ~=LCTypes(L)) = NaN;
    MSEopt_all1 = temp(:);
    
    [any_nan_row,~] = find(isnan(MSEopt_all1));
    MSEopt_all1(any_nan_row, :) = [];
    
    temp = MSE2;
    temp(LCmodis ~=LCTypes(L)) = NaN;
    MSEopt_all2 = temp(:);
    
    [any_nan_row,~] = find(isnan(MSEopt_all2));
    MSEopt_all2(any_nan_row, :) = [];
    
    temp = MSE3;
    temp(LCmodis ~=LCTypes(L)) = NaN;
    MSEopt_all3 = temp(:);
    
    [any_nan_row,~] = find(isnan(MSEopt_all3));
    MSEopt_all3(any_nan_row, :) = [];
    
    temp = MSE4;
    temp(LCmodis ~=LCTypes(L)) = NaN;
    MSEopt_all4 = temp(:);
    
    [any_nan_row,~] = find(isnan(MSEopt_all4));
    MSEopt_all4(any_nan_row, :) = [];
    
    rowSize = [size(MSEopt_all0,1);size(MSEopt_all1,1);size(MSEopt_all2,1);size(MSEopt_all3,1);size(MSEopt_all4,1)];
    rowSize = max(rowSize);
    
    tempMSELC = NaN(rowSize,5);    
    tempMSELC(1:size(MSEopt_all0,1),1) = MSEopt_all0;
    tempMSELC(1:size(MSEopt_all1,1),2) = MSEopt_all1;
    tempMSELC(1:size(MSEopt_all2,1),3) = MSEopt_all2;
    tempMSELC(1:size(MSEopt_all3,1),4) = MSEopt_all3;
    tempMSELC(1:size(MSEopt_all4,1),5) = MSEopt_all4;
    
    eval(['MSELC',num2str(LCTypes(L)), '= tempMSELC;'])
    
    rowSizes = [rowSizes;rowSize];
    
end

noMSEow = max(rowSizes);

MSE_allval = NaN(noMSEow,30);
MSE_allval(1:size(MSELC1,1),1:5) = MSELC1;
MSE_allval(1:size(MSELC2,1),6:10) = MSELC2;
MSE_allval(1:size(MSELC3,1),11:15) = MSELC3;
MSE_allval(1:size(MSELC4,1),16:20) = MSELC4;
MSE_allval(1:size(MSELC5,1),21:25) = MSELC5;
MSE_allval(1:size(MSELC6,1),26:30) = MSELC6;

%% k data

rowSizes = [];
for L = 1:size(LCTypes,1)
        
    temp = k4;
    temp(LCmodis ~=LCTypes(L)) = NaN;
    k_all = temp(:);
    
    [any_nan_row,~] = find(isnan(k_all));
    k_all(any_nan_row, :) = [];    
    
    eval(['kLC',num2str(LCTypes(L)), '= k_all;'])
    
    rowSizes = [rowSizes;size(k_all,1)];
    
end

noRow = max(rowSizes);

kk_all = NaN(noRow,6);
kk_all(1:size(kLC1,1),1) = kLC1;
kk_all(1:size(kLC2,1),2) = kLC2;
kk_all(1:size(kLC3,1),3) = kLC3;
kk_all(1:size(kLC4,1),4) = kLC4;
kk_all(1:size(kLC5,1),5) = kLC5;
kk_all(1:size(kLC6,1),6) = kLC6;

%% Scoring validation results

Rankall = NaN(size(R1,1),size(R1,2),4);
idxSeq = 1:4;
rnks = 1:4;
for r = 1:size(R1,1)
    for c = 1:size(R1,2)
        
        tempR = Rall(r,c,:);        
        tempN = Nall(r,c,:);
        if sum(~isnan(tempR(:))) ==4
            tempDS = [idxSeq(:),tempN(:),tempR(:)];            
            tempDS = sortrows(tempDS, -3);            
            tempDS = [tempDS,rnks'];            
            for k = 2:4
                [p, ~, ~, ~] = corr_rtest(tempDS(1,3), tempDS(k,3), tempDS(1,2), tempDS(k,2));
                if p(2) >= 0.05 % staticacally identical
                    tempDS(k,4) = tempDS(1,4);
                    
                end
            end
            
            tempDS = sortrows(tempDS, 1);            
            Rankall(r,c,:) = tempDS(:,4);            
            
        end
    end    
end

pctR = [];
for L = 1:size(LCTypes,1)
    
    % R
    temp = Rankall;
    temp(repmat(LCmodis,1,1,4) ~=LCTypes(L)) = NaN;
    temp = 4-temp;
    
    temp1 = temp(:,:,1); temp1 = temp1(:);
    temp2 = temp(:,:,2); temp2 = temp2(:);
    temp3 = temp(:,:,3); temp3 = temp3(:);
    temp4 = temp(:,:,4); temp4 = temp4(:);
    
    nocell1 = nanmean(temp1);
    nocell2 = nanmean(temp2);
    nocell3 = nanmean(temp3);
    nocell4 = nanmean(temp4);    
    
    pctR = [pctR;nocell1,nocell2,nocell3,nocell4];    
    
end




% pctR = [];
% pctRMSE = [];
% for L = 1:size(LCTypes,1)
%     
%     % R        
%     temp = maxRidx;
%     temp(LCmodis ~=LCTypes(L)) = NaN;
%     temp = temp(:);   
%     
%     nocell1 = sum(temp==1);
%     nocell2 = sum(temp==2);
%     nocell3 = sum(temp==3);
%     nocell4 = sum(temp==4);
%     
%     nocellTotal = nocell1+nocell2+nocell3+nocell4;
%     
%     nocell1 = nocell1/nocellTotal*100;
%     nocell2 = nocell2/nocellTotal*100;
%     nocell3 = nocell3/nocellTotal*100;
%     nocell4 = nocell4/nocellTotal*100;    
%     
%     pctR = [pctR;nocell1,nocell2,nocell3,nocell4];   
%     
%     % RMSE
%     temp = minRMSEidx;
%     temp(LCmodis ~=LCTypes(L)) = NaN;
%     temp = temp(:);   
%     
%     nocell1 = sum(temp==1);
%     nocell2 = sum(temp==2);
%     nocell3 = sum(temp==3);
%     nocell4 = sum(temp==4);
%     
%     nocellTotal = nocell1+nocell2+nocell3+nocell4;
%     
%     nocell1 = nocell1/nocellTotal*100;
%     nocell2 = nocell2/nocellTotal*100;
%     nocell3 = nocell3/nocellTotal*100;
%     nocell4 = nocell4/nocellTotal*100;    
%     
%     pctRMSE = [pctRMSE;nocell1,nocell2,nocell3,nocell4];      
%     
% end

%% Comparing calibration / validation

figure(5)
set(gcf, 'Units', 'Normalized', 'OuterPosition', [0 0 1 1]);

%===========================
% subplot(3,3,1:3)
% positions = [1:0.35:2.5,3:0.35:4.5,5:0.35:6.5,7:0.35:8.5,9:0.35:10.5,11:0.35:12.5];
% 
% boxplot(R_all,'positions', positions);
% h=findobj(gca,'tag','Outliers'); delete(h);
% % axis square
% 
% ylabel('R_{cal}')
% set(gca, 'YAxisLocation','left');
% set(gca,'xtick',...
%     [mean(positions(1:5)) mean(positions(6:10)) mean(positions(11:15)) mean(positions(16:20)) mean(positions(21:25)) mean(positions(26:30))])
% set(gca,'xticklabel',{'Forest (F)','Shrub (S)','Wood (W)','Grass (G)','Crop (C)','Barren (B)'})
% % set(gca,'xticklabel',{'','','','','',''})
% % a = get(gca,'children');
% h = findobj(gca, 'Tag', 'Box');
% 
% lines = findobj(gcf, 'type', 'line', 'Tag', 'Median');
% set(lines, 'Color', 'k');
% 
% color = ['b', 'g', 'r', 'k','w',...
%     'b', 'g', 'r', 'k','w',...
%     'b', 'g', 'r', 'k','w',...
%     'b', 'g', 'r', 'k','w',...
%     'b', 'g', 'r', 'k','w',...
%     'b', 'g', 'r', 'k','w'];
% 
% for j=1:length(h)
%    patch(get(h(j),'XData'),get(h(j),'YData'),color(j),'FaceAlpha',0.3);
%    
% end
% 
% hold on
% plot([0 13],[0 0],'k:')
% hold off
% 
% c = get(gca, 'Children');
% legend(c(2:6), 'Original_{raw}', 'Original_{cal}', 'Linear', 'Logistic', 'Exponential',...
%     'Orientation', 'horizontal','Location','northoutside');
% set(gca, 'YLim', [-0.6,1.05]);
% set(gca, 'YTick', -0.5:0.5:1.0);
% 
% % title('R by LC')
% set(gca,'fontsize',12);
% set(findall(gcf,'type','text'),'fontSize',12);

%%%====================
subplot(3,4,1:4)
positions = [1:0.35:2.5,3:0.35:4.5,5:0.35:6.5,7:0.35:8.5,9:0.35:10.5,11:0.35:12.5];

boxplot(R_allval,'positions', positions);
h=findobj(gca,'tag','Outliers'); delete(h);
% axis square

ylabel('R_{val}')
set(gca, 'YAxisLocation','left');
set(gca,'xtick',...
    [mean(positions(1:5)) mean(positions(6:10)) mean(positions(11:15)) mean(positions(16:20)) mean(positions(21:25)) mean(positions(26:30))])
set(gca,'xticklabel',{'Forest (F)','Shrub (S)','Wood (W)','Grass (G)','Crop (C)','Barren (B)'})

% a = get(gca,'children');
h = findobj(gca, 'Tag', 'Box');

lines = findobj(gcf, 'type', 'line', 'Tag', 'Median');
set(lines, 'Color', 'k');

color = ['b', 'g', 'r', 'k','w',...
    'b', 'g', 'r', 'k','w',...
    'b', 'g', 'r', 'k','w',...
    'b', 'g', 'r', 'k','w',...
    'b', 'g', 'r', 'k','w',...
    'b', 'g', 'r', 'k','w'];

for j=1:length(h)
   patch(get(h(j),'XData'),get(h(j),'YData'),color(j),'FaceAlpha',0.3);
   
end

hold on
plot([0 13],[0 0],'k:')
hold off

c = get(gca, 'Children');
legend(c(2:6), 'Original_{raw}', 'Original_{cal}', 'Logistic', 'Exponential', 'Linear',...
    'Orientation', 'horizontal','Location','northoutside');

set(gca, 'YLim', [-0.6,1.05]);
set(gca, 'YTick', -0.5:0.5:1.0);

set(gca,'fontsize',12);
set(findall(gcf,'type','text'),'fontSize',12);

%%%====================
subplot(3,4,9:12)
positions = [1:0.35:2.5,3:0.35:4.5,5:0.35:6.5,7:0.35:8.5,9:0.35:10.5,11:0.35:12.5];
% positions = [1:0.40:2.5,3:0.40:4.5,5:0.40:6.5,7:0.40:8.5,9:0.40:10.5,11:0.40:12.5];

boxplot(sqrt(MSE_allval),'positions', positions);
h=findobj(gca,'tag','Outliers'); delete(h);
% axis square

ylabel('RMSE_{Val}')
set(gca, 'YAxisLocation','left');
set(gca,'xtick',...
    [mean(positions(1:5)) mean(positions(6:10)) mean(positions(11:15)) mean(positions(16:20)) mean(positions(21:25)) mean(positions(26:30))])
% set(gca,'xtick',...
%     [mean(positions(1:4)) mean(positions(5:8)) mean(positions(9:12)) mean(positions(13:16)) mean(positions(17:20)) mean(positions(21:24))])
set(gca,'xticklabel',{'F','S','W','G','C','B'})

% a = get(gca,'children');
h = findobj(gca, 'Tag', 'Box');

lines = findobj(gcf, 'type', 'line', 'Tag', 'Median');
set(lines, 'Color', 'k');

color = ['b', 'g', 'r', 'k','w',...
    'b', 'g', 'r', 'k','w',...
    'b', 'g', 'r', 'k','w',...
    'b', 'g', 'r', 'k','w',...
    'b', 'g', 'r', 'k','w',...
    'b', 'g', 'r', 'k','w'];

for j=1:length(h)
   patch(get(h(j),'XData'),get(h(j),'YData'),color(j),'FaceAlpha',0.3);
   
end

% hold on
% plot([0 13],[0 0],'k:')
% hold off

set(gca, 'YLim', [0,1.6]);
set(gca, 'YTick', 0:0.5:1.5);

set(gca,'fontsize',12);
set(findall(gcf,'type','text'),'fontSize',12);

%%%======================
name = {'F','S','W','G','C','B'};

subplot(3,4,5:8)
b = bar(pctR);

b(1).FaceColor = 'k'; b(1).FaceAlpha = 0.3;
b(2).FaceColor = 'r'; b(2).FaceAlpha = 0.3;
b(3).FaceColor = 'g'; b(3).FaceAlpha = 0.3;
b(4).FaceColor = 'b'; b(4).FaceAlpha = 0.3;

% bar(pctR,'stacked')
set(gca,'xticklabel',name)
ylabel('Scores by high R')

set(gca, 'YLim', [0,3.3]);
set(gca, 'YTick', 0:3);

set(gca,'fontsize',12);
set(findall(gcf,'type','text'),'fontSize',12);

% subplot(3,4,11:12)
% b = bar(pctRMSE);
% 
% b(1).FaceColor = 'k'; b(1).FaceAlpha = 0.3;
% b(2).FaceColor = 'r'; b(2).FaceAlpha = 0.3;
% b(3).FaceColor = 'g'; b(3).FaceAlpha = 0.3;
% b(4).FaceColor = 'b'; b(4).FaceAlpha = 0.3;
% 
% % bar(pctR,'stacked')
% set(gca,'xticklabel',name)
% ylabel('Cells with Lowest RMSE (%)')
% 
% set(gca,'fontsize',12);
% set(findall(gcf,'type','text'),'fontSize',12);

saveas(gcf,'R_comparison_CalVal_revision_daily','tif');

%% showing R maps of cal/val periods, k map and k boxplot

latlim=[min(Y(:)), max(Y(:))]; lonlim=[min(X(:)), max(X(:))]; % you can change this latlim and lonlim to define the window you want to show
coast=load('coast');
load worldlo

figure(6)
set(gcf, 'Units', 'Normalized', 'OuterPosition', [0 0 1 1]);
%===========================
% subplot(2,3,1)
% axesm('MapProjection','eqdcylin',...
%     'MapLatLimit',latlim,'MapLonLimit',lonlim,...
%     'MLineLocation',10, 'PLineLocation',10,...
%     'MLabelParallel','south','Grid','on')
% 
% hold on
% 
% mapData = Mopt3;
% % mapData(isnan(mapData)) = -1.001;
% pcolorm(Y,X,mapData);
% framem('FEdgeColor','black','FLineWidth',1)
% mlabel('MLabelLocation',10,'FontSize',8)
% plabel('PLabelLocation',10,'FontSize',8)
% axis off
% axis tight
% 
% h = displaym(POline(2)); % coastline only
% set(h,'color','k')
% 
% hold off
% 
% caxis([-1,1])
% cr = jet;
% % cr = [[1,1,1];jet];
% colormap(gca, cr)
% h2 = colorbar;
% ylabel(h2, 'R_{cal}');
% 
% set(gca,'fontsize',15);
% set(findall(gcf,'type','text'),'fontSize',15);

%===========================
% subplot(1,3,1)
% axesm('MapProjection','eqdcylin',...
%     'MapLatLimit',latlim,'MapLonLimit',lonlim,...
%     'MLineLocation',10, 'PLineLocation',10,...
%     'MLabelParallel','south','Grid','on')
% 
% hold on
% 
% mapData = R3;
% % mapData(isnan(mapData)) = -1.001;
% pcolorm(Y,X,mapData);
% framem('FEdgeColor','black','FLineWidth',1)
% mlabel('MLabelLocation',10,'FontSize',8)
% % plabel('PLabelLocation',10,'FontSize',8)
% axis off
% axis tight
% 
% h = displaym(POline(2)); % coastline only
% set(h,'color','k')
% 
% hold off
% 
% caxis([-1,1])
% cr = jet;
% % cr = [[1,1,1];jet];
% colormap(gca, cr)
% h2 = colorbar;
% ylabel(h2, 'R_{val}');
% 
% set(gca,'fontsize',15);
% set(findall(gcf,'type','text'),'fontSize',15);

%===========================
% subplot(2,3,3)
% axesm('MapProjection','eqdcylin',...
%     'MapLatLimit',latlim,'MapLonLimit',lonlim,...
%     'MLineLocation',10, 'PLineLocation',10,...
%     'MLabelParallel','south','Grid','on')
% 
% hold on
% 
% mapData = Mopt3 - R3;
% % mapData(isnan(mapData)) = -1.001;
% pcolorm(Y,X,mapData);
% framem('FEdgeColor','black','FLineWidth',1)
% mlabel('MLabelLocation',10,'FontSize',8)
% % plabel('PLabelLocation',10,'FontSize',8)
% axis off
% axis tight
% 
% h = displaym(POline(2)); % coastline only
% set(h,'color','k')
% 
% hold off
% 
% caxis([-0.4,0.4])
% cr = parula;
% % cr = [[1,1,1];jet];
% colormap(gca, cr)
% h2 = colorbar;
% ylabel(h2, 'R_{cal} - R_{val}');
% 
% set(gca,'fontsize',15);
% set(findall(gcf,'type','text'),'fontSize',15);

%===========================
subplot(1,2,1)

axesm('MapProjection','eqdcylin',...
    'MapLatLimit',latlim,'MapLonLimit',lonlim,...
    'MLineLocation',10, 'PLineLocation',10,...
    'MLabelParallel','south','Grid','on')

hold on

mapData = k4;
% mapData(isnan(mapData)) = -0.001;
pcolorm(Y,X,mapData);
framem('FEdgeColor','black','FLineWidth',1)
mlabel('MLabelLocation',10,'FontSize',8)
plabel('PLabelLocation',10,'FontSize',8)
axis off
axis tight

h = displaym(POline(2)); % coastline only
set(h,'color','k')

hold off

cr=cbrewer('seq', 'YlGnBu', 100);
% cr = [[1,1,1];cr];
colormap(gca, cr)
h3 = colorbar;
caxis([0,2])
set(h3,'YTick',0:0.5:2)
ylabel(h3, '{\it k}');
set(gca,'fontsize',18);
set(findall(gcf,'type','text'),'fontSize',18);

%===========================
subplot(1,2,2)

boxplot(kk_all);
h=findobj(gca,'tag','Outliers'); delete(h);
axis square

ylabel('{\it k}')
set(gca, 'YAxisLocation','right');
set(gca,'xtick')
set(gca,'xticklabel',{'F','S','W','G','C','B'})
a = get(gca,'children');
h = findobj(gca, 'Tag', 'Box');

lines = findobj(gcf, 'type', 'line', 'Tag', 'Median');
set(lines, 'Color', 'k','linewidth',2);

color = [...
    255/255,255/255,51/255;...
    255/255,127/255,0/255;...
    152/255,78/255,163/255;...
    77/255,175/255,74/255;...
    55/255,126/255,184/255;...
    228/255,26/255,28/255;...
    ];

for j=1:length(h)
   patch(get(h(j),'XData'),get(h(j),'YData'),color(j,:),'FaceAlpha',.7);
end
% c = get(gca, 'Children');
% legend(c(1:2), 'Raw', 'Optimized','Orientation', 'horizontal');
set(gca, 'YLim', [0,0.42]);
set(gca, 'YTick', 0:0.1:0.4);

% title('k by LC')
set(gca,'fontsize',18);
set(findall(gcf,'type','text'),'fontSize',18);

%===========================
saveas(gcf,'k_Val_revision_daily','tif');

% close all

%% LC Map

load('HRS_data.mat'); % Loading observations over HRSs
Shp = shaperead('HRS_shape\HRS_222_WGS84.shp'); % Shape file of all HRSs
ListShp = {Shp.Station_Nu};

stnIDs = {'212209', '215004', '216004', '218001','318076','405238', '408202','410061','410734','613146'};
stnClass  = {'B1', 'B1', 'B1', 'B1','B2','A1', 'A1','A1','B2','B2'};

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
% cr = [[1,1,1];cr];
colormap(gca, cr)
% h3 = colorbar;
% h3 = colorbar('Ticks',1.5:6.5,...
%     'TickLabels',...
%     {['Forest (',num2str(PctForest),'%)'],...
%     ['Shrub (',num2str(PctShrub),'%)'],...
%     ['Wood (',num2str(PctWood),'%)'],...
%     ['Grass (',num2str(PctGrass),'%)'],...
%     ['Crop (',num2str(PctCrop),'%)'],...
%     ['Unvegetation (',num2str(PctUnveg),'%)']},...
%     'Location', 'westoutside');
% ylabel(h3, 'Land cover');

set(gca,'fontsize',15);
set(findall(gcf,'type','text'),'fontSize',15);

%===========================

saveas(gcf,'map_LC','tif');

%% CZ map with stn location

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
no_stn_network=[];
kk = 1;
LC = [];
Area = [];
Coord = [];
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
    
    tempLCmodis = LCmodis;
    tempLCmodis(tempMask==0) = NaN;
    tempTotalNoCell = sum(~isnan(tempLCmodis(:)));
    tempPctForest = round(sum(tempLCmodis(:) == 1)/tempTotalNoCell*100);
    tempPctShrub = round(sum(tempLCmodis(:) == 2)/tempTotalNoCell*100);
    tempPctWood = round(sum(tempLCmodis(:) == 3)/tempTotalNoCell*100);
    tempPctGrass = round(sum(tempLCmodis(:) == 4)/tempTotalNoCell*100);
    tempPctCrop = round(sum(tempLCmodis(:) == 5)/tempTotalNoCell*100);
    tempPctUnveg = round(sum(tempLCmodis(:) == 6)/tempTotalNoCell*100);
    
    tempLC = [tempPctForest,tempPctShrub,tempPctWood,tempPctGrass,tempPctCrop,tempPctUnveg];
    
    LC = [LC;tempLC];
    
    tempArea = Shp(Idx).Cat_Area__;
    Area = [Area;tempArea];
    
    Coord = [Coord; Shp(Idx).Latitude,Shp(Idx).Longitude];
    
    plotm(ry, rx,'r-','LineWidth',lw);
    
%     plotm(Dataset_all{Idx, 3}, Dataset_all{Idx, 4},...
%         'r+','MarkerSize', msize,'LineWidth',lw);
    
%     plotm(Dataset_all{Idx, 3}, Dataset_all{Idx, 4},...
%         'ko','MarkerSize', msize,'LineWidth',lw);
    
    textm(Dataset_all{Idx, 3}+0.1, Dataset_all{Idx, 4}+0.1,num2str(kk), 'FontSize',msize*2,'Color','r');
    
    kk = kk+1;
    
end

hold off

Forest = LC(:,1);
Shrub = LC(:,2);
Wood = LC(:,3);
Grass = LC(:,4);
Crop = LC(:,5);
Unveg = LC(:,6);
IDs = stnIDs(1,selIdx)'; 
Cls = stnClass(1,selIdx)';
Lat = Coord(:,1);
Lon = Coord(:,2);

tblLC = table(IDs, Lat, Lon, Cls, Area,Forest,Shrub,Wood,Grass,Crop,Unveg);

%===========================

% saveas(gcf,'map_CZ_locations_daily','tif');


%% Calculating optimization results for HRS catchments

optResults = [];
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
    
    tempMraw = Mraw1;
    tempMraw(tempMask==0) = NaN;
    meanMraw = nanmean(tempMraw(:));
    
    tempMopt = Mopt3;
    tempMopt(tempMask==0) = NaN;
    meanMopt = nanmean(tempMopt(:));
    
    tempk = k3;
    tempk(tempMask==0) = NaN;
    meank = nanmean(tempk(:));
    
    optResults = [optResults;meanMraw, meanMopt,meank];    
    
end



%===========================

saveas(gcf,'map_CZ_locations_daily','tif');

