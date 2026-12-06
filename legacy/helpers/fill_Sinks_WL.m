function Filled_DEM = fill_Sinks_WL(Output_Path,demName)

np_Path =  'C:\SAGA-GIS\';

fillSinkCmd = [np_Path , 'saga_cmd ta_preprocessor 4',' ',...
    '-ELEV ',Output_Path,demName,'.tif',' ',...
    '-FILLED ',Output_Path,demName,'fel.sgrd'];
[~,~] = system(fillSinkCmd);

fillSinkCmd1 = [np_Path , 'saga_cmd io_gdal 2',' ',...
    '-GRIDS ',Output_Path,demName,'fel.sgrd',' ',...
    '-FILE ',Output_Path,demName,'fel.tif'];
[~,~] = system(fillSinkCmd1);

[Filled_DEM,~] = geotiffread([Output_Path,demName,'fel.tif']);
end

