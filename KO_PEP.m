clear; clc;
close all
format long
%% Dataset preparation
fprintf('=================================== Dataset preparation ===================================\n');

% Set import options for reading the Excel file
opts = detectImportOptions('KO_PEP.xlsx', 'Sheet', 'KO');
opts.DataRange = 'A4'; 
% Read the data table from the specified Excel sheet
T = readtable('KO_PEP.xlsx', opts);

% Extraction of timestamps and high/low prices for KO and PEP stocks from the table
timestamp = T{:, 1};       % Timestamp
high_KO    = T{:, 3};      % high KO
low_KO   = T{:, 4};        % low KO
high_PEP    = T{:, 9};     % high PEP
low_PEP  = T{:, 10};       % low PEP

% Filter out rows where any of the high or low price data is missing (NaN)
valid_idx = ~isnan(high_KO ) & ~isnan(low_KO) & ~isnan(high_PEP) & ~isnan(low_PEP);
timestamp = timestamp(valid_idx);
high_KO = high_KO(valid_idx);
low_KO = low_KO(valid_idx);
high_PEP = high_PEP(valid_idx);
low_PEP = low_PEP(valid_idx);


% Computation of mid prices for KO and PEP as the average of high and low prices
mid_KO = 0.5*(high_KO + low_KO);
mid_PEP = 0.5*(high_PEP + low_PEP);
% Log returns' calculation of KO relative to PEP based on the mid prices
Rt = log(mid_KO./mid_PEP);

% Data cleaning to remove potential outliers
[Rt_IS_cleaned, Rt_OS, time_IS_cleaned, time_OS] = cleaner(Rt, timestamp, 48);
% Data filtering for the requested time interval 
flag = [];
[Rt_IS_filtered, Rt_OS_Filtered] = filter_NY(time_IS_cleaned, time_OS, Rt_IS_cleaned, Rt_OS, 8, 16, flag);

% Calibration of the three parameters
% Since the calibration is performed over a yearly interval, delta T is set 
% as the reciprocal of the number of business days in a year, i.e., 1/252
deltaT = 1/252;   
[eta_hat, k_hat, sigma_hat] = calibration(Rt_IS_filtered, deltaT, 1);

% Process simulation
Rt_0 = table2array(Rt_IS_filtered(:, 2));     % Initial condition
n_sim = 10000;                                % Number of simulations
rng(42);                                      % Set the random number generator seed to 42 for reproducibility
[sigma_hat_i, k_hat_i, eta_hat_i] = simulation(Rt_0, n_sim, deltaT, eta_hat, k_hat, sigma_hat);

% Confidence intervals at a 5% significance level (i.e., 95% confidence level)
alpha=0.05;
ci_k     = prctile(k_hat_i,     [2.5, 97.5]);
ci_sigma = prctile(sigma_hat_i, [2.5, 97.5]);
ci_eta   = prctile(eta_hat_i,   [2.5, 97.5]);
% Print of the results
fprintf('=== Confidence intervals for KO_PEP ===\n');
print_MLE_CI(k_hat, eta_hat, sigma_hat, alpha, ci_k, ci_sigma, ci_eta,k_hat_i, sigma_hat_i, eta_hat_i);

%% Question C
fprintf('=================================== Question C ===================================\n');

l = -1.960;                            % Stop loss level
f = 1;
c_vals = linspace(0.0001, 1.00, 100);   % Vector of transaction costs
% Computation of the optimal values for d, u, transaction costs, and all parameters 
% necessary for the analysis
[d_vals, u_vals, d_star, u_star, c_bar, SIGMA, theta, C, expected_C] = pair_futures(mid_KO, mid_PEP, sigma_hat, k_hat, l, f, c_vals);
flag = 2;
% Plot of the bands vs the transaction costs
plot_BANDSvsCOST(c_vals, d_vals, u_vals, c_bar, d_star, u_star, flag)

n = 1;
% Evaluation of the annual return and plot of the trading trading vs the bands
[X_OS, value, ann_pct_return] = long_run_futures(Rt_OS_Filtered, eta_hat, theta, SIGMA, u_star, d_star, l, c_bar, f, n);

%% Question D
fprintf('=================================== Question D ===================================\n');

% Estimation of the optimal leverage according to the theory framework
f_max = 100;
[opt_lev] = optimalLeverage(SIGMA, theta, c_bar, l, f_max);
% Analysis with different values of the leverage
f = [1, 2, 5,opt_lev];
[rtn, mu_vector] = run_leverage(X_OS, SIGMA, theta, c_bar, l, n, f, opt_lev);
% Print of the results
fprintf('===Returns for different values if the leverage (values in percentage)===\n')
fprintf('Optimal leverage: %.3f\n', opt_lev);
fprintf('Return for a leverage of 1: %.3f\n', rtn(1, 1)*100);
fprintf('Return for a leverage of 5: %.3f\n', rtn(2, 1)*100);
fprintf('Return for a leverage of opt: %.3f\n', rtn(3, 1)*100);

%% In this section the confidence intervals for different values of the leverage are computed assuming a constant stop-loss
% Within the loop: computation of the optimal bands, evaluation of μ, assessment 
% of confidence intervals, and plotting of the results

tic
for i=1:length(f)
[u_star, d_star] = bands(c_bar, l, SIGMA, theta, f(i));
value = evaluate_mu(d_star, u_star, c_bar, theta, l, SIGMA, f(i));
[ci_d, ci_u, ci_mu] = confidenceIntervalAdv(sigma_hat_i, k_hat_i, l, expected_C, f(i));

fprintf('===Leverage: [%.5f]===\n', f(i));
fprintf('===Values of d,u,mu===\n');
fprintf('d, u, mu: [%.15f, %.15f, %.15f]\n', d_star, u_star, value);
fprintf('===Confidence intervals for d,u,mu===\n')
fprintf('95%% CI per d :     [%.15f, %.15f]\n', ci_d(1),     ci_d(2));
fprintf('95%% CI per u: [%.15f, %.15f]\n', ci_u(1), ci_u(2));
fprintf('95%% CI per mu:   [%.15f, %.15f]\n', ci_mu(1),   ci_mu(2));
end
toc

%% Question E
fprintf('=================================== Question E ===================================\n');
% New analysis with different values of leverages and stop losses

% Vector of fixed leverages + optimal leverage (will be calculated)
f_fixed = [1, 2, 5]; % Leve fisse
% Vector of stop-losses
l_vector = [-1.282, -1.645, -1.96, -2.326];

% Initialization of a matrix to store the results for all combinations
% 3 fixed leverages * 4 stop-losses + 4 optimal leverages * 4 stop-losses = 16 total rows
total_combinations = (length(f_fixed) + 1) * length(l_vector);
matrix = zeros(total_combinations, 7);
row = 1;

% First part: fixed leverages (1, 2, 5) for all stop-losses
for k = 1:length(f_fixed)
    f = f_fixed(k);
    
    % For the fixed leverage f, perform the analysis for all stop-losses
    [ann_return_vector, u_star, d_star, mu_lev_stop_loss, trade_time] = ...
        run_stop_loss(X_OS, c_bar, SIGMA, theta, n, f);
    
    % Construction of a 4x7 block with results for all stop-loss levels
    % Columns: [stop_loss, leverage, d_star, u_star, trade_time*theta, mu_lev_stop_loss, ann_return]
    block = [l_vector(:), f * ones(4,1), d_star(:), u_star(:), trade_time(:)*theta, mu_lev_stop_loss(:), ann_return_vector(:)];
    
    % Insert the block into the main matrix
    matrix(row:row+3, :) = block;
    row = row + 4;
end

% Second part: optimal leverage (different for every stop-loss)
for j = 1:length(l_vector)
    l = l_vector(j);
    
    % Calculation of the optimal leverage for this specific stop-loss
    [opt_lev] = optimalLeverage(SIGMA, theta, c_bar, l, f_max);
    
    % Analysis for the optimal leverage
    [ann_return_vector, u_star, d_star, mu_lev_stop_loss, trade_time] = ...
        run_stop_loss(X_OS, c_bar, SIGMA, theta, n, opt_lev);
    
   % Extract only the result for the j-th stop-loss
    ann_return_single = ann_return_vector(j);
    u_star_single = u_star(j);
    d_star_single = d_star(j);
    mu_lev_stop_loss_single = mu_lev_stop_loss(j);
    trade_time_single = trade_time(j);
    
    % Add the row for this combination (optimal leverage, specific stop-loss)
    matrix(row, :) = [l, opt_lev, d_star_single, u_star_single, ...
                     trade_time_single*theta, mu_lev_stop_loss_single, ann_return_single];
    
    row = row + 1;
end
% Plot of the results
figure;
plot(X_OS, 'black'); hold on;
yline(-1.282, "red", 'LineWidth', 1.5)
yline( -1.645, "red", 'LineWidth', 1.5)
yline(-1.96, "red", 'LineWidth', 1.5)
yline(-2.326, "red", 'LineWidth', 1.5)
xlabel('time');
ylabel('log-price process');
legend('OU process','stop losses');

%% Print of the final matrix
T = array2table(matrix, ...
    'VariableNames', {'l', 'f', 'd_star', 'u_star', 'T_trade', 'mu_lev', 'ann_return'});
disp(T)

