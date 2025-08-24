function proportion = computeTimeProportion(startDate, split, endDate)

    validateattributes(startDate, {'datetime'}, {'scalar'});
    validateattributes(endDate, {'datetime'}, {'scalar'});

    if ~(isdatetime(split) || isa(split, 'calendarDuration'))
        error('Split must be a datetime or calendarDuration.');
    end

    % Determine the Split Date
    if isa(split, 'calendarDuration')
        splitDate = startDate + split;
    else
        splitDate = split;
    end

    % Ensure splitDate is within bounds
    if splitDate < startDate || splitDate > endDate
        error('Split date must lie within the start and end dates.');
    end

    %Compute Proportions Using ACT/365 Convention
    elapsed = yearfrac(startDate, splitDate, 3);   % 3 = ACT/365
    total   = yearfrac(startDate, endDate, 3);

    % Return Clamped Proportion
    proportion = max(0, min(1, elapsed / total));
end