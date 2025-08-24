%% Analysis with the new dataset 
% In this section, the following pairs will be considered:
% Pair 1= RXA/IKA
% Pair 2= OATA/OEA
clear; clc;
close all
format long

%% Point G - Dataset preparation
fprintf('=================================== Question G ===================================\n');

% Set import options for reading the Excel file
opts_new = detectImportOptions('GovernativeFutures.xlsx', 'Sheet', 'sheet1');
opts_new.DataRange = 'A1'; 
% Read the data table from the specified Excel sheet
T = readtable('GovernativeFutures.xlsx', opts_new);

% Extraction of timestamps, mid prices, and log-return series (Rt) for the two pairs
[timestamp, mid_IKA, mid_OATA, mid_OEA, mid_RXA, Rt_pair_1, Rt_pair_2]=dataset_preparation_pair(T);
% Data cleaning to remove potential outliers
[Rt_pair_1_IS_cleaned, Rt_pair_1_OS, time_IS_cleaned, time_OS] = cleaner(Rt_pair_1, timestamp, 4);
[Rt_pair_2_IS_cleaned, Rt_pair_2_OS, ~, ~] = cleaner(Rt_pair_2, timestamp, 4);
% Data filtering for the requested time interval (we are considering 8:00-16:00)
flag = [];
[Rt_pair_1_IS_filtered, Rt_OS_1_Filtered] = filter_NY(time_IS_cleaned, time_OS, Rt_pair_1_IS_cleaned, Rt_pair_1_OS, 8, 16, flag);
[Rt_pair_2_IS_filtered, Rt_OS_2_Filtered] = filter_NY(time_IS_cleaned, time_OS, Rt_pair_2_IS_cleaned, Rt_pair_2_OS, 8, 16, flag);

% Calibration of the three parameters
deltaT = (2/3)/height(Rt_pair_2_IS_filtered);  % 2/3 since the calibration is performed over an 4-month period within a 6-month dataset
[eta_hat_pair_1, k_hat_pair_1, sigma_hat_pair_1] = calibration(Rt_pair_1_IS_filtered, deltaT, 1);
[eta_hat_pair_2, k_hat_pair_2, sigma_hat_pair_2] = calibration(Rt_pair_2_IS_filtered, deltaT, 1);

% Process simulation
n_sim = 10000;         % Number of simulations
rng(42);               % Set the random number generator seed to 42 for reproducibility
Rt_0_pair_1 = table2array(Rt_pair_1_IS_filtered(:, 2));    % Initial condition pair 1
Rt_0_pair_2 = table2array(Rt_pair_2_IS_filtered(:, 2));    % Initial condition pair 2
[sigma_hat_i_pair_1, k_hat_i_pair_1, eta_hat_i_pair_1] = simulation(Rt_0_pair_1, n_sim, deltaT, eta_hat_pair_1, k_hat_pair_1, sigma_hat_pair_1);
[sigma_hat_i_pair_2, k_hat_i_pair_2, eta_hat_i_pair_2] = simulation(Rt_0_pair_2, n_sim, deltaT, eta_hat_pair_2, k_hat_pair_2, sigma_hat_pair_2);

% Confidence intervals at a 5% significance level (i.e., 95% confidence
% level) for both pairs
alpha=0.05;
ci_k_pair_1     = prctile(k_hat_i_pair_1,    [2.5, 97.5]);
ci_sigma_pair_1 = prctile(sigma_hat_i_pair_1, [2.5, 97.5]);
ci_eta_pair_1   = prctile(eta_hat_i_pair_1,   [2.5, 97.5]);

ci_k_pair_2     = prctile(k_hat_i_pair_2,   [2.5, 97.5]);
ci_sigma_pair_2 = prctile(sigma_hat_i_pair_2, [2.5, 97.5]);
ci_eta_pair_2   = prctile(eta_hat_i_pair_2,   [2.5, 97.5]);
% Print of the results
fprintf('===Parameters for pair 1===\n');
print_MLE_CI(k_hat_pair_1, eta_hat_pair_1, sigma_hat_pair_1, alpha, ci_k_pair_1, ci_sigma_pair_1, ci_eta_pair_1, k_hat_i_pair_1, sigma_hat_i_pair_1, eta_hat_i_pair_1)
fprintf('===Parameters for pair 2===\n');
print_MLE_CI(k_hat_pair_2, eta_hat_pair_2, sigma_hat_pair_2, alpha, ci_k_pair_2, ci_sigma_pair_2, ci_eta_pair_2, k_hat_i_pair_2, sigma_hat_i_pair_2, eta_hat_i_pair_2)

%% Question G.C
fprintf('=================================== Question G.C ===================================\n');
l = -1.645;       % Stop-loss level
f = 1;            % Leverage
c_vals = linspace(0.001, 1.00, 100);    % Vector of transaction costs

% Computation of the optimal values for d, u, transaction costs, and all parameters 
% necessary for the analysis
[d_vals_pair_1, u_vals_pair_1, d_star_pair_1, u_star_pair_1, c_bar_pair_1, SIGMA_pair_1, theta_pair_1, C_pair_1, expected_C_pair_1] = pair_futures(mid_RXA, mid_IKA, sigma_hat_pair_1, k_hat_pair_1, l, f, c_vals);
[d_vals_pair_2, u_vals_pair_2, d_star_pair_2, u_star_pair_2, c_bar_pair_2, SIGMA_pair_2, theta_pair_2, C_pair_2, expected_C_pair_2] = pair_futures(mid_OATA, mid_OEA, sigma_hat_pair_2, k_hat_pair_2, l, f, c_vals);

% Plot of the bands vs the transaction costs for both pairs
flag = 2;
plot_BANDSvsCOST(c_vals, d_vals_pair_1, u_vals_pair_1, c_bar_pair_1, d_star_pair_1, u_star_pair_1, flag)

plot_BANDSvsCOST(c_vals, d_vals_pair_2, u_vals_pair_2, c_bar_pair_2, d_star_pair_2, u_star_pair_2, flag)

fprintf('Estimate transaction cost pair 1: %.6f\n', c_bar_pair_1')
fprintf('Estimate transaction cost pair 2: %.6f\n', c_bar_pair_2')

%% Testing of the strategy on OS dataset for both pairs
n = 6;
fprintf('===Results per pair 1===\n');
[X_OS_pair_1, value_pair_1, ann_pct_return_pair_1] = long_run_futures(Rt_OS_1_Filtered, eta_hat_pair_1, theta_pair_1, SIGMA_pair_1, u_star_pair_1, d_star_pair_1, l, c_bar_pair_1, f, n);

fprintf('===Results per pair 2===\n');
[X_OS_pair_2, value_pair_2, ann_pct_return_pair_2] = long_run_futures(Rt_OS_2_Filtered, eta_hat_pair_2, theta_pair_2, SIGMA_pair_2, u_star_pair_2, d_star_pair_2, l, c_bar_pair_2, f, n);
 
%% G.D
fprintf('=================================== Question G.D ===================================\n');

% Estimation of the optimal leverage for pair 1 according to the theory framework
f_max = 100;
[opt_lev_1] = optimalLeverage(SIGMA_pair_1, theta_pair_1, c_bar_pair_1, l, f_max);
f_pair_1 = [1, 2, 5, 10, 20, 30, 40, 50, 60, 70, 80, 90, opt_lev_1];    % Definition of a vector of leverages

% Estimation of the optimal leverage for pair 2 according to the theory framework
[opt_lev_2] = optimalLeverage(SIGMA_pair_2, theta_pair_2, c_bar_pair_2, l, f_max);
f_pair_2 = [1, 2, 5, 10, 20, 30, 40, 50, 60, 70, opt_lev_2];    % Definition of a vector of leverages

% Analysis with different values of the leverage
[rtn_pair_1, mu_vector_pair_1] = run_leverage(X_OS_pair_1, SIGMA_pair_1, theta_pair_1, c_bar_pair_1, l, n, f_pair_1, opt_lev_1);
[rtn_pair_2, mu_vector_pair_2] = run_leverage(X_OS_pair_2, SIGMA_pair_2, theta_pair_2, c_bar_pair_2, l, n, f_pair_2, opt_lev_2);

%% In this section the confidence intervals for different values of the leverage are computed assuming a constant stop-loss
% Within the loop: computation of the optimal bands, evaluation of μ, assessment 
% of confidence intervals, and plotting of the results
f_pair_1 = [1, 2, 5, opt_lev_1];
f_pair_2 = [1, 2, 5, opt_lev_2];
fprintf('===Results for pair 1===\n');
for i=1:length(f_pair_1)
[u_star_pair_1, d_star_pair_1] = bands(c_bar_pair_1, l, SIGMA_pair_1, theta_pair_1, f_pair_1(i));
value_1 = evaluate_mu(d_star_pair_1, u_star_pair_1, c_bar_pair_1, theta_pair_1, l, SIGMA_pair_1, f_pair_1(i));
[ci_d_1, ci_u_1, ci_mu_1] = confidenceIntervalAdv(sigma_hat_i_pair_1, k_hat_i_pair_1, l, expected_C_pair_1, f_pair_1(i));
fprintf('===Leverage for pair 1: [%.5f]===\n', f_pair_1(i));
fprintf('===Values of d,u,mu===\n')
fprintf('d, u, mu: [%.15f, %.15f, %.15f]\n', d_star_pair_1, u_star_pair_1, value_1);
fprintf('===Confidence intervals for d,u,mu===\n')
fprintf('95%% CI per d :     [%.15f, %.15f]\n', ci_d_1(1),     ci_d_1(2));
fprintf('95%% CI per u: [%.15f, %.15f]\n', ci_u_1(1), ci_u_1(2));
fprintf('95%% CI per mu:   [%.15f, %.15f]\n', ci_mu_1(1),   ci_mu_1(2));
end

fprintf('===Results for pair 2===\n');
for i=1:length(f_pair_2)
[u_star_pair_2, d_star_pair_2] = bands(c_bar_pair_2, l, SIGMA_pair_2, theta_pair_2, f_pair_2(i));
value_2 = evaluate_mu(d_star_pair_2, u_star_pair_2, c_bar_pair_2, theta_pair_2, l, SIGMA_pair_2, f_pair_2(i));
[ci_d_2, ci_u_2, ci_mu_2] = confidenceIntervalAdv(sigma_hat_i_pair_2, k_hat_i_pair_2, l, expected_C_pair_2, f_pair_2(i));
fprintf('===Leverage for pair 2: [%.5f]===\n', f_pair_2(i));
fprintf('===Values of d,u,mu===\n')
fprintf('d, u, mu: [%.15f, %.15f, %.15f]\n', d_star_pair_2, u_star_pair_2, value_2);
fprintf('===Confidence intervals for d,u,mu===\n')
fprintf('95%% CI per d :     [%.15f, %.15f]\n', ci_d_2(1),     ci_d_2(2));
fprintf('95%% CI per u: [%.15f, %.15f]\n', ci_u_2(1), ci_u_2(2));
fprintf('95%% CI per mu:   [%.15f, %.15f]\n', ci_mu_2(1),   ci_mu_2(2));
end


%% G.E
fprintf('=================================== Question G.E ===================================\n');
% Analysis for pairs with corrected optimal leverage calculation

% Vector of fixed leverages (the optimal ones will be calculated for each stop-loss)
f_fixed = [1, 2, 5]; 
l_vector = [-1.282, -1.645, -1.96, -2.326];    % Vector of stop losses

% Initialization of the matrices to store the results for all combinations
% We will have 3 fixed leverages * 4 stop-losses + 4 optimal leverages * 4
% stop-losses = 16 rows per pair
total_combinations = (length(f_fixed) + 1) * length(l_vector);
matrix_pair_1 = zeros(total_combinations, 7);
matrix_pair_2 = zeros(total_combinations, 7);
n = 6;
row = 1;

% First part: fixed leverages (1, 2, 5) for all stop losses
for k = 1:length(f_fixed)
    f_1 = f_fixed(k);
    f_2 = f_fixed(k);
    
    % For fixed leverage, we perform the analysis for all stop-loss levels
    [ann_return_vector_pair_1, u_star_pair_1, d_star_pair_1, mu_lev_stop_loss_pair_1, trade_time_pair_1] = ...
        run_stop_loss(X_OS_pair_1, c_bar_pair_1, SIGMA_pair_1, theta_pair_1, n, f_1);
    [ann_return_vector_pair_2, u_star_pair_2, d_star_pair_2, mu_lev_stop_loss_pair_2, trade_time_pair_2] = ...
        run_stop_loss(X_OS_pair_2, c_bar_pair_2, SIGMA_pair_2, theta_pair_2, n, f_2);
    
    % Construction of 4x7 blocks with results for all stop-loss levels
    block_pair_1 = [l_vector(:), f_1 * ones(4,1), d_star_pair_1(:), u_star_pair_1(:), ...
                    trade_time_pair_1(:)*theta_pair_1, mu_lev_stop_loss_pair_1(:), ann_return_vector_pair_1(:)];
    block_pair_2 = [l_vector(:), f_2 * ones(4,1), d_star_pair_2(:), u_star_pair_2(:), ...
                    trade_time_pair_2(:)*theta_pair_2, mu_lev_stop_loss_pair_2(:), ann_return_vector_pair_2(:)];
    
    % Insert the blocks into the main matrices
    matrix_pair_1(row:row+3, :) = block_pair_1;
    matrix_pair_2(row:row+3, :) = block_pair_2;
    row = row + 4;
end

% Second part: optimal leverage (different for every stop loss)
for j = 1:length(l_vector)
    l = l_vector(j);
    
    % Compute the optimal leverage for this specific stop-loss for both pairs
    [opt_lev_pair_1] = optimalLeverage(SIGMA_pair_1, theta_pair_1, c_bar_pair_1, l, f_max);
    [opt_lev_pair_2] = optimalLeverage(SIGMA_pair_2, theta_pair_2, c_bar_pair_2, l, f_max);
    
    % Analysis for the optimal leverages 
    [ann_return_vector_pair_1, u_star_pair_1, d_star_pair_1, mu_lev_stop_loss_pair_1, trade_time_pair_1] = ...
        run_stop_loss(X_OS_pair_1, c_bar_pair_1, SIGMA_pair_1, theta_pair_1, n, opt_lev_pair_1);
    [ann_return_vector_pair_2, u_star_pair_2, d_star_pair_2, mu_lev_stop_loss_pair_2, trade_time_pair_2] = ...
        run_stop_loss(X_OS_pair_2, c_bar_pair_2, SIGMA_pair_2, theta_pair_2, n, opt_lev_pair_2);
    
    % Extract only the results for the j-th stop-loss
    % Pair 1
    ann_return_single_1 = ann_return_vector_pair_1(j);
    u_star_single_1 = u_star_pair_1(j);
    d_star_single_1 = d_star_pair_1(j);
    mu_lev_stop_loss_single_1 = mu_lev_stop_loss_pair_1(j);
    trade_time_single_1 = trade_time_pair_1(j);
    
    % Pair 2
    ann_return_single_2 = ann_return_vector_pair_2(j);
    u_star_single_2 = u_star_pair_2(j);
    d_star_single_2 = d_star_pair_2(j);
    mu_lev_stop_loss_single_2 = mu_lev_stop_loss_pair_2(j);
    trade_time_single_2 = trade_time_pair_2(j);
    
    % Add the rows for this combination (optimal leverage, specific stop-loss
    matrix_pair_1(row, :) = [l, opt_lev_pair_1, d_star_single_1, u_star_single_1, ...
                            trade_time_single_1*theta_pair_1, mu_lev_stop_loss_single_1, ann_return_single_1];
    matrix_pair_2(row, :) = [l, opt_lev_pair_2, d_star_single_2, u_star_single_2, ...
                            trade_time_single_2*theta_pair_2, mu_lev_stop_loss_single_2, ann_return_single_2];
    
    row = row + 1;
end
% Plot of the results
figure;
plot(X_OS_pair_1, 'black'); hold on;
yline(-1.282, "red", 'LineWidth', 1.5)
yline( -1.645, "red", 'LineWidth', 1.5)
yline(-1.96, "red", 'LineWidth', 1.5)
yline(-2.326, "red", 'LineWidth', 1.5)
xlabel('time');
ylabel('log-price process');
legend('OU process','stop losses');

figure;
plot(X_OS_pair_2, 'black'); hold on;
yline(-1.282, "red", 'LineWidth', 1.5)
yline( -1.645, "red", 'LineWidth', 1.5)
yline(-1.96, "red", 'LineWidth', 1.5)
yline(-2.326, "red", 'LineWidth', 1.5)
xlabel('time');
ylabel('log-price process');
legend('OU process','stop losses');
%% Print of the final matrices
T_1 = array2table(matrix_pair_1, ...
    'VariableNames', {'l_vector', 'f_pair', 'd_star', 'u_star', 'T_trade', 'mu_lev', 'ann_return'});
T_2 = array2table(matrix_pair_2, ...
    'VariableNames', {'l_vector', 'f', 'd_star', 'u_star', 'T_trade', 'mu_lev', 'ann_return'});
disp(T_1)
disp(T_2)



