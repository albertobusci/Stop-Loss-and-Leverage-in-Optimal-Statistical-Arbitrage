function [ci_d, ci_u, ci_mu] = confidenceIntervalAdv(sigma_hat_i, k_hat_i, l, expected_C, f)
   % Computes confidence intervals for optimal bands d, u and parameter mu
    % using a faster procedure instead of single optimization.
    %
    % Inputs:
    % - sigma_hat_i: vector of estimated volatilities
    % - k_hat_i: vector of parameters k
    % - l: stop loss
    % - expected_C: expected transaction costs 
    % - f: leverage 
    %
    % Outputs:
    % - ci_d: Confidence interval for d (2.5% and 97.5% percentiles)
    % - ci_u: Confidence interval for u (2.5% and 97.5% percentiles)
    % - ci_mu: Confidence interval for mu (2.5% and 97.5% percentiles)

    % Compute normalized sigma and theta vectors 
    SIGMA_vec = sigma_hat_i ./ sqrt(2 * k_hat_i);
    theta_vec = 1 ./ k_hat_i;
    % Compute normalized cost parameter 
    c_bar_vec = expected_C ./ SIGMA_vec;
    % Number of data points
    n = length(sigma_hat_i);
    
    % Define ranges for sigma, theta, and c based on min/max values
    sigma_range = [min(SIGMA_vec), max(SIGMA_vec)];
    theta_range = [min(theta_vec), max(theta_vec)];
    c_range = [min(c_bar_vec), max(c_bar_vec)];
    
    % Griglie ridotte per lookup
    n_sigma = 20;   % number of points in sigma grid
    n_theta = 20;   % number of points in theta grid
    n_c = 25;       % number of points in cost grid
    
    % Create linearly spaced grids
    sigma_grid = linspace(sigma_range(1), sigma_range(2), n_sigma);
    theta_grid = linspace(theta_range(1), theta_range(2), n_theta);
    c_grid = linspace(c_range(1), c_range(2), n_c);
    
    % Pre-calcola lookup table
    fprintf('Creating table %dx%dx%d...', n_sigma, n_theta, n_c);
    
    % 3D lookup tables
    D = zeros(n_sigma, n_theta, n_c);
    U = zeros(n_sigma, n_theta, n_c);
    
    % Optimization options for constrained minimization
    opts = optimoptions('fmincon',...
        'Display', 'none',...
        'Algorithm', 'sqp',...
        'MaxIterations', 100,...  
        'OptimalityTolerance', 1e-4,...  
        'StepTolerance', 1e-4,...
        'UseParallel', false);
    
   % Prepare all combinations of indices for the lookup grid
    lookup_combinations = [];
    for i = 1:n_sigma
        for j = 1:n_theta
            for k = 1:n_c
                lookup_combinations = [lookup_combinations; i, j, k];
            end
        end
    end
    
     % Number of combinations for loop
    n_combinations = size(lookup_combinations, 1);
    d_lookup_flat = zeros(n_combinations, 1);
    u_lookup_flat = zeros(n_combinations, 1);
    
    % Precompute values for erfi function on a fixed grid for interpolation
    x_grid = linspace(-3, 3, 200);  % Meno punti
    erfi_grid = erfi(x_grid);
    sqrt2 = sqrt(2);
    
    % Use parallel loop to compute optimization for all grid points
    parfor idx = 1:n_combinations
        combo = lookup_combinations(idx, :);
        i = combo(1); j = combo(2); k = combo(3);
        
        sigma = sigma_grid(i);
        theta = theta_grid(j);
        c = c_grid(k);
        
        % Performing optimization to get optimal d and u at grid point
        [d_val, u_val] = optimize_single_fast(c, l, sigma, theta, f, x_grid, erfi_grid, sqrt2, opts);
        d_lookup_flat(idx) = d_val;
        u_lookup_flat(idx) = u_val;
    end
    
    % Reshaping flat results into 3D lookup tables matching the grids
    idx = 1;
    for i = 1:n_sigma
        for j = 1:n_theta
            for k = 1:n_c
                D(i,j,k) = d_lookup_flat(idx);
                U(i,j,k) = u_lookup_flat(idx);
                idx = idx + 1;
            end
        end
    end
    
    fprintf(' Done!\n');
    
    % Interpolate results for each data point based on lookup table
    fprintf('Interpolating %d points...', n);
    
    % Preallocation of the output vectors
    d_star = zeros(n, 1);
    u_star = zeros(n, 1);
    mu_star = zeros(n, 1);
    
     % Loop over all data points
    for i = 1:n
        % Interpolation of d and u from the 3D lookup table using current parameters
        d_star(i) = interp3D_fast(SIGMA_vec(i), theta_vec(i), c_bar_vec(i), ...
                                 sigma_grid, theta_grid, c_grid, D);
        u_star(i) = interp3D_fast(SIGMA_vec(i), theta_vec(i), c_bar_vec(i), ...
                                 sigma_grid, theta_grid, c_grid, U);
        
        % Computation of mu using the optimized bands and parameters
        mu_star(i) = evaluate_mu_fast(d_star(i), u_star(i), c_bar_vec(i), ...
                                     theta_vec(i), l, SIGMA_vec(i), f);
    end
    
    fprintf(' Done!\n');
    
    % Calculation of the 95% confidence intervals (2.5th and 97.5th percentiles)
    ci_d = prctile(d_star, [2.5, 97.5]);
    ci_u = prctile(u_star, [2.5, 97.5]);
    ci_mu = prctile(mu_star, [2.5, 97.5]);
end

function [d_val, u_val] = optimize_single_fast(c, l, sigma, theta, f, x_grid, erfi_grid, sqrt2, opts)
    % Optimizes the parameters d and u for given inputs with constraints,
    % using a fast approximate objective function.
    %
    % Inputs:
    % - c, l, sigma, theta, f: parameters related to cost, leverage, volatility and time
    % - x_grid, erfi_grid, sqrt2: precomputed values for efficient error function interpolation
    % - opts: optimization options for fmincon
    
    % Constant factor
    factor = 2 / (theta * pi);
    
    % Define fast interpolated error function difference
    erfid = @(x,y) interp1(x_grid, erfi_grid, x/sqrt2, 'linear', 0) - ...
                   interp1(x_grid, erfi_grid, y/sqrt2, 'linear', 0);
    
    % Definition of upper and lower bounds for optimization variables [d, u]
    lb = [l + 0.01, l + c];
    ub = [min(0.5, l + 1.5), 2.5];
    
    % Linear inequality constraints A*x <= b
    A = [1, -1; -1, 0; 1, -1];
    b = [-c; -l; 0];
    
    % Initial guess
    x0 = [l + 0.1, l + c + 0.1];
    
    % Definition of the objective function
    mu = @(x) factor * (log_term_fast(x(1), x(2), c, sigma, f) / erfid(x(2), x(1)) + ...
                        log_term_fast(x(1), l, c, sigma, f) / erfid(x(1), l));
    
    try
        [xopt, ~] = fmincon(@(x)-mu(x), x0, A, b, [], [], lb, ub, [], opts);
        d_val = xopt(1);
        u_val = xopt(2);
    catch
        % Return lower bound values in case of optimization failure
        d_val = lb(1);
        u_val = lb(2);
    end
end

function val = interp3D_fast(sigma, theta, c, sigma_grid, theta_grid, c_grid, lookup_table)
% This function performs fast 3D linear interpolation on the lookup table for given parameters.
    %
    % Inputs:
    % - sigma, theta, c: interpolation points
    % - sigma_grid, theta_grid, c_grid: grid points defining the lookup table
    % - lookup_table: 3D matrix of precomputed values
    %
    % Output:
    % - val: interpolated value

    % Interp3 expects inputs in the order (X, Y, Z)
    % Here grids are reordered with permute to match interp3's expected format
    val = interp3(theta_grid, sigma_grid, c_grid, ...
                  permute(lookup_table, [2,1,3]), theta, sigma, c, 'linear');
    
    % Handle NaN
    if isnan(val)
        val = lookup_table(1,1,1);  
    end
end

function lt = log_term_fast(d, ref, c, sigma, f)
    % This function omputes a fast logarithmic term used in mu calculation
    %
    % Inputs:
    % - d, ref, c, sigma, f: parameters involved in the formula
    %
    % Output:
    % - lt: computed logarithmic value
    exponent = sigma * (ref - d - c);
    
    if exponent > 50  % Overflow protection
        lt = exponent + log(f);
    else
        exp_term = exp(exponent);
        if exp_term > 1e10
            lt = exponent + log(f);
        else
            lt = log(1 + f*(exp_term - 1));
        end
    end
end

function mu_val = evaluate_mu_fast(d, u, c, theta, l, sigma, f)
    % This function calculates the mu parameter using optimized d and u, with inputs:
    % transaction cost c, time parameter theta, stop loss l,
    % volatility sigma, and leverage f.
  
    factor = 2 / (theta * pi);
    
    % Calculation of the differences of imaginary error function values
    sqrt2 = sqrt(2);
    erfi_diff1 = erfi(u/sqrt2) - erfi(d/sqrt2);
    erfi_diff2 = erfi(d/sqrt2) - erfi(l/sqrt2);
    % Log terms
    lt1 = log_term_fast(d, u, c, sigma, f);
    lt2 = log_term_fast(d, l, c, sigma, f);
    % Final mu value
    mu_val = factor * (lt1 / erfi_diff1 + lt2 / erfi_diff2);
end