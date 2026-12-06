function fun_pre_LAIClim_daily(dd,date_list_selected,dataFolder,ouputFld, ListShp,maskAll,LCs)

outFile = [ouputFld,'\DS_',num2str(dd),'.mat'];
if exist(outFile, 'file') == 0
    tic
    DS = NaN(1, size(ListShp,2)*3);
    
    yyyymmdd  = date_list_selected(dd,1);
    disp([num2str(yyyymmdd),': ',num2str(dd),'/',num2str(size(date_list_selected,1))])
    
    [LAI,~] = geotiffread([dataFolder,'/','LAI_',num2str(yyyymmdd),'.tif']);
    
    for  i = 1:size(ListShp,2)
        
        tempMask = maskAll(:,:,i);
        tempLAI = LAI;
        tempLAI(tempMask==0) = NaN;
        
        LCtemp = LCs(:,:,i);
        
        tempLAI_all = [];
        for m = [1,3,2] % Tree, Crop , Pasture
            
            tempVI = tempLAI;
            tempVI(m~=LCtemp) = NaN;
            tempVI = nanmean(tempVI(:));
            
            tempLAI_all = [tempLAI_all, tempVI];
            
        end
        
        DS(1,3*i-2:3*i) = tempLAI_all;
        
    end
    
    save(outFile,'DS','-v7.3');
    toc
    
end

end