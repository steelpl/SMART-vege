function outputData = fun_double2int(inputData)

outputData = 10000*inputData; 
outputData(isnan(outputData)) = -2147483648; 
outputData = int32(outputData);

end

