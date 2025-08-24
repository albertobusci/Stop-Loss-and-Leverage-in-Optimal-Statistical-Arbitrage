function [outliers] = outliersDetector(dataset)

    Q1 = quantile(dataset, 0.25);  % First quartile (25° percentile)
    Q3 = quantile(dataset, 0.75);  % Third quartile (75° percentile)
    IQR = Q3 - Q1;                 % interquartile interval
    
    lower_bound = Q1 - 3 * IQR;    % Inferior limit for the outliers
    upper_bound = Q3 + 3 * IQR;    % Superior limit for the outliers
    
    % outlier identification
    outliers = (dataset < lower_bound) | (dataset > upper_bound);
    
end