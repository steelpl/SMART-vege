function outputData = fun_int2double(inputData)

outputData = double(inputData); 
outputData(outputData == -2147483648) = NaN; 
outputData = 0.0001*outputData;

end

