function [Rt_IS_filtered, Rt_OS, time_IS_filtered, ts_OS] = cleaner(Rt, timestamp, n)
    
    % === This function split the dataset and clean it from the outlier ===
   
    timestamp = datetime(timestamp, 'InputFormat', 'yyyy-MM-dd HH:mm:ss');
    
    % extraction of the time interval
    start_date = timestamp(1);
    end_date = timestamp(end);
    total_months = calmonths(between(start_date, end_date, 'months'));
    split_date = start_date + calmonths(n);
    
    % Splitting the dataset
    IS_idx = timestamp < split_date;
    OS_idx = timestamp >= split_date;

    Rt_IS = Rt(IS_idx);

    Rt_OS = Rt(OS_idx);
    ts_OS = timestamp(OS_idx);

    % === Extreme outlier identification ===

    outliers_IS = outliersDetector(Rt_IS);
    
    % 1) Find the indexes
    idx_extreme_IS = find(outliers_IS);    % posizioni in Rt_IS
    
    % 2) obtain the relative timestamps for IS and OS 
    ts_IS = timestamp(IS_idx);  
    
    % 3) clean the IS timestamp and its relative values of Rt
    times_extreme_IS  = ts_IS(idx_extreme_IS);
    values_extreme_IS = Rt_IS(idx_extreme_IS);

    fprintf('Outlier IS: %d found\n', sum(outliers_IS));

    % === Antipersistent outlier identification ====

    % calculation of the IQR for IS
    IQR_IS = iqr(Rt_IS);
    
    % Removing the antipersistent outlier from IS
    [Rt_IS_filtered, time_IS_filtered, idx_removed_IS] = removeAntipersistentOutliers(Rt_IS, timestamp(IS_idx), IQR_IS);
    

    fprintf('Antipersistent outliers removed in IS: %d\n', length(idx_removed_IS));
    
    % 1) Original IS timestamp
    orig_ts_IS = ts_IS;       
      
    
    % 2) index of the antipersistent outlier removed
    idx_ap_IS = idx_removed_IS;   
 
    
    % 3) extraction of the timestamp and its relative values of Rt
    times_ap_IS  = orig_ts_IS(idx_ap_IS);
    values_ap_IS = Rt_IS(idx_ap_IS);

    fprintf('\n--- Antipersistent outliers IS (%d punti) ---\n', numel(idx_ap_IS));
    for k = 1:numel(idx_ap_IS)
        fprintf('%s  →  Rt = %.6f\n', char(times_ap_IS(k)), values_ap_IS(k));
    end
end