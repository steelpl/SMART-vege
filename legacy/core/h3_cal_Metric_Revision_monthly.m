% clear; close all; clc;
% %% Scriped by : Seokhyeon Kim
% %% Date : 27-11-2018
% %% Matlab version : R201b
% %% Objectives : to calibrate beta
% 
% %% User define
% 
% period = 'val'; %'cal', 'val', 'all'
% 
% fillValue = -9999; scaleFactor = 1000;
% 
% %% Initial setting
% 
% load(['LAI_monthly_', period, '.mat']); % LAI_monthly
% 
% load(['LAI_monthly_hat_', period, '0.mat']); % LAI_monthly_hat
% LAI_monthly_hat0 = LAI_monthly_hat;
% 
% load(['LAI_monthly_hat_', period, '1.mat']); % LAI_monthly_hat
% LAI_monthly_hat1 = LAI_monthly_hat;
% 
% load(['LAI_monthly_hat_', period, '2.mat']); % LAI_monthly_hat
% LAI_monthly_hat2 = LAI_monthly_hat;
% 
% load(['LAI_monthly_hat_', period, '3.mat']); % LAI_monthly_hat
% LAI_monthly_hat3 = LAI_monthly_hat;
% 
% load(['LAI_monthly_hat_', period, '4.mat']); % LAI_monthly_hat
% LAI_monthly_hat4 = LAI_monthly_hat;
% 
% [meanLAI,~] = geotiffread(['LAI_mean_',period,'.tif']);
% 
% nRows = size(meanLAI,1); nCols = size(meanLAI,2);

%% Optimizing beta

R0 = NaN(nRows, nCols); 
R1 = NaN(nRows, nCols); 
R2 = NaN(nRows, nCols); 
R3 = NaN(nRows, nCols); 
R4 = NaN(nRows, nCols); 

MSE0 = NaN(nRows, nCols); 
MSE1 = NaN(nRows, nCols); 
MSE2 = NaN(nRows, nCols); 
MSE3 = NaN(nRows, nCols); 
MSE4 = NaN(nRows, nCols); 

N0 = NaN(nRows, nCols); 
N1 = NaN(nRows, nCols); 
N2 = NaN(nRows, nCols); 
N3 = NaN(nRows, nCols); 
N4 = NaN(nRows, nCols); 
for row = 1:nRows
    disp([num2str(row), '/', num2str(nRows)])
    
    for col = 1:nCols
        
        if ~isnan(meanLAI(row,col))
            
            LAIMonthly = LAI_monthly(row,col,:); LAIMonthly = LAIMonthly(:);
            LAIMonthly = double(LAIMonthly); LAIMonthly(LAIMonthly==fillValue) = NaN;
            LAIMonthly = LAIMonthly/scaleFactor;
            
            LAIMonthly_hat0 = LAI_monthly_hat0(row,col,:); LAIMonthly_hat0 = LAIMonthly_hat0(:);
            LAIMonthly_hat0 = double(LAIMonthly_hat0); LAIMonthly_hat0(LAIMonthly_hat0==fillValue) = NaN;
            LAIMonthly_hat0 = LAIMonthly_hat0/scaleFactor;
            
            LAIMonthly_hat1 = LAI_monthly_hat1(row,col,:); LAIMonthly_hat1 = LAIMonthly_hat1(:);
            LAIMonthly_hat1 = double(LAIMonthly_hat1); LAIMonthly_hat1(LAIMonthly_hat1==fillValue) = NaN;
            LAIMonthly_hat1 = LAIMonthly_hat1/scaleFactor;
            
            LAIMonthly_hat2 = LAI_monthly_hat2(row,col,:); LAIMonthly_hat2 = LAIMonthly_hat2(:);
            LAIMonthly_hat2 = double(LAIMonthly_hat2); LAIMonthly_hat2(LAIMonthly_hat2==fillValue) = NaN;
            LAIMonthly_hat2 = LAIMonthly_hat2/scaleFactor;
            
            LAIMonthly_hat3 = LAI_monthly_hat3(row,col,:); LAIMonthly_hat3 = LAIMonthly_hat3(:);
            LAIMonthly_hat3 = double(LAIMonthly_hat3); LAIMonthly_hat3(LAIMonthly_hat3==fillValue) = NaN;
            LAIMonthly_hat3 = LAIMonthly_hat3/scaleFactor;
            
            LAIMonthly_hat4 = LAI_monthly_hat4(row,col,:); LAIMonthly_hat4 = LAIMonthly_hat4(:);
            LAIMonthly_hat4 = double(LAIMonthly_hat4); LAIMonthly_hat4(LAIMonthly_hat4==fillValue) = NaN;
            LAIMonthly_hat4 = LAIMonthly_hat4/scaleFactor;
            
            % R            
            tempR0 = corr(LAIMonthly, LAIMonthly_hat0, 'rows', 'pairwise');
            tempR1 = corr(LAIMonthly, LAIMonthly_hat1, 'rows', 'pairwise');
            tempR2 = corr(LAIMonthly, LAIMonthly_hat2, 'rows', 'pairwise');
            tempR3 = corr(LAIMonthly, LAIMonthly_hat3, 'rows', 'pairwise');
            tempR4 = corr(LAIMonthly, LAIMonthly_hat4, 'rows', 'pairwise');
            
            R0(row, col) = tempR0;
            R1(row, col) = tempR1;
            R2(row, col) = tempR2;
            R3(row, col) = tempR3;
            R4(row, col) = tempR4;
            
            tempN0 = sum(~isnan(LAIMonthly) & ~isnan(LAIMonthly_hat0));
            tempN1 = sum(~isnan(LAIMonthly) & ~isnan(LAIMonthly_hat1));
            tempN2 = sum(~isnan(LAIMonthly) & ~isnan(LAIMonthly_hat2));
            tempN3 = sum(~isnan(LAIMonthly) & ~isnan(LAIMonthly_hat3));
            tempN4 = sum(~isnan(LAIMonthly) & ~isnan(LAIMonthly_hat4));
            
            N0(row, col) = tempN0;
            N1(row, col) = tempN1;
            N2(row, col) = tempN2;
            N3(row, col) = tempN3;
            N4(row, col) = tempN4;
            
%             try
%                 [p, z, ~, ~] = corr_rtest(tempR1, tempR2, tempN1, tempN2);
%                 disp(num2str(p(2)))
%             catch
%                 
%             end
            
            % MSE           
            tempMSE0 = nanmean((LAIMonthly - LAIMonthly_hat0).^2);
            tempMSE1 = nanmean((LAIMonthly - LAIMonthly_hat1).^2);
            tempMSE2 = nanmean((LAIMonthly - LAIMonthly_hat2).^2);
            tempMSE3 = nanmean((LAIMonthly - LAIMonthly_hat3).^2);
            tempMSE4 = nanmean((LAIMonthly - LAIMonthly_hat4).^2);            
            
            MSE0(row, col) = tempMSE0;
            MSE1(row, col) = tempMSE1;
            MSE2(row, col) = tempMSE2;
            MSE3(row, col) = tempMSE3;
            MSE4(row, col) = tempMSE4;
            
        end
        
    end
end

%% Saving results

save(['LAI_monthly_Metric_',period,'0.mat'],'R0','MSE0','N0');
save(['LAI_monthly_Metric_',period,'1.mat'],'R1','MSE1','N1');
save(['LAI_monthly_Metric_',period,'2.mat'],'R2','MSE2','N2');
save(['LAI_monthly_Metric_',period,'3.mat'],'R3','MSE3','N3');
save(['LAI_monthly_Metric_',period,'4.mat'],'R4','MSE4','N4');