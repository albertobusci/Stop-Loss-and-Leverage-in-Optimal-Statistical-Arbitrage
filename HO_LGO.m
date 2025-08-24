clear; clc;
close all
format long
%% Question A
fprintf('=================================== Question A ===================================\n');
tic
theta = 0.041;    % OU parameters
sigma = 0.0147;   % Calibrated sigma
l = -1.960;       % Stop-loss level (in S unit)
c_vals = linspace(0.001, 0.75, 100);   % Transaction cost (in S unit)
f = 1;            % Leverage
[d_vals, u_vals] = maximize_mu(c_vals, l, sigma, theta, f);  % Maximization of μ

% === Plot of the results ===
plot_BANDSvsCOST(c_vals, d_vals, u_vals,[],[],[],1);

toc
%% Question B
fprintf('=================================== Question B ===================================\n');

% Set import options for reading the Excel file
opts = detectImportOptions('HO-LGO.xlsm', 'Sheet', 'HO-LGO 30min');
opts.DataRange = 'A3'; 
% Read the data table from the specified Excel sheet
T = readtable('HO-LGO.xlsm', opts);

% Extraction of bids and asks as well as Rt
[Rt, timestamp, bid_HO, bid_LGO, ask_HO, ask_LGO]= dataset_preparation(T);

% Data cleaning to remove potential outliers
[Rt_IS_filtered, Rt_OS_filtered, time_IS_filtered, time_OS_filtered] = cleaner(Rt, timestamp, 9);

% Data filtering for the requested time interval (9:00-16:00)
time_IS_NY = time_IS_filtered;
time_OS_NY = time_OS_filtered;
flag = 1;
[Rt_IS_NY_Filtered, ~] = filter_NY(time_IS_NY, time_OS_NY, Rt_IS_filtered, Rt_OS_filtered, 9, 16, flag);

% Calibration of the three parameters
deltaT = 0.75/height(Rt_IS_NY_Filtered);       % 0.75 since the calibration is performed over a 9-month period within a 12-month year
[eta_hat, k_hat, sigma_hat] = calibration(Rt_IS_NY_Filtered, deltaT, 1);

% Process simulation
Rt_0 = table2array(Rt_IS_NY_Filtered(:, 2));    % Initial condition
n_sim = 10000;                                  % Number of simulations
rng(42);                                        % Set the random number generator seed to 42 for reproducibility
[sigma_hat_i, k_hat_i, eta_hat_i] = simulation(Rt_0, n_sim, deltaT, eta_hat, k_hat, sigma_hat);

% Confidence intervals at a 5% significance level (i.e., 95% confidence level)
alpha=0.05;
ci_k     = prctile(k_hat_i,     [2.5, 97.5]);
ci_sigma = prctile(sigma_hat_i, [2.5, 97.5]);
ci_eta   = prctile(eta_hat_i,   [2.5, 97.5]);

print_MLE_CI(k_hat, eta_hat, sigma_hat, alpha, ci_k, ci_sigma, ci_eta,k_hat_i, sigma_hat_i, eta_hat_i);   % Print of the results 

%% New dataset preparation with the new time interval 8:00-16:00
% Data filtering for the requested time interval (8:00-16:00)
flag = 1;
[Rt_IS_NY_Filtered, ~] = filter_NY(time_IS_NY, time_OS_NY, Rt_IS_filtered, Rt_OS_filtered, 8, 16, flag);

% Calibration of the three parameters
deltaT = 0.75/height(Rt_IS_NY_Filtered);         % 0.75 since the calibration is performed over a 9-month period within a 12-month year 
[eta_hat, k_hat, sigma_hat] = calibration(Rt_IS_NY_Filtered, deltaT, 1);

% Process simulation
Rt_0 = table2array(Rt_IS_NY_Filtered(:, 2));     % Initial condition
n_sim = 10000;                                   % Number of simulations
rng(42);                                         % Set the random number generator seed to 42 for reproducibility
[sigma_hat_i, k_hat_i, eta_hat_i] = simulation(Rt_0, n_sim, deltaT, eta_hat, k_hat, sigma_hat);

% Confidence intervals at a 5% significance level (i.e., 95% confidence level)
ci_k     = prctile(k_hat_i,     [2.5, 97.5]);
ci_sigma = prctile(sigma_hat_i, [2.5, 97.5]);
ci_eta   = prctile(eta_hat_i,   [2.5, 97.5]);

fprintf('=== Confidence intervals for 8-16 ===\n');
print_MLE_CI(k_hat, eta_hat, sigma_hat, alpha, ci_k, ci_sigma, ci_eta,k_hat_i, sigma_hat_i, eta_hat_i);      % Print of the results

%% Question C
fprintf('=================================== Question C ===================================\n');

% Estimation of the transaction cost parameter 
flag = 1;
[C, expected_C, SIGMA, c_bar, theta]=computeC(bid_HO, bid_LGO, ask_HO, ask_LGO, flag, timestamp, time_IS_NY,time_OS_NY, sigma_hat, k_hat);
% Plot of the histogram
plot_c_histogram(C, SIGMA);

l = -1.645;                              % Stop-loss level (in S unit)
c_vals = linspace(0.001, 0.75, 100);    % Transaction costs (in S unit)
f=1;
% Computation of the optimal bands
[u_star, d_star] = bands(c_bar, l, SIGMA, theta, f);

% Plot of the results
flag = 2;
plot_BANDSvsCOST(c_vals, d_vals, u_vals, c_bar, d_star, u_star, flag)


%% Evaluation of the trading strategy on the Out-of-Sample dataset

% Data filtering for round-the-clock data (with the exception of
% the time interval 17:00-20:00, when one of the two markets is closed)
[~, Rt_OS_NY_Filtered] = filter_NY(time_IS_NY, time_OS_NY, Rt_IS_filtered, Rt_OS_filtered, 17, 20, flag);
% Evaluation of the normalized process
X_OS = (table2array(Rt_OS_NY_Filtered(:,2)) - eta_hat)/SIGMA; 
% Plot of price process
plot_XOS(X_OS, d_star, u_star, l);
% Evaluation of the maximum transaction cost
[C_max, p_pls, p_mns]=maximum_transaction_cost(d_star, u_star, l);
f = 1;
% Computation of the annual return to assess the performance of the trading strategy.
% Since the return is calculated over a 3-month period, which corresponds to a quarter of a year, 
% the annualized return is obtained by multiplying by 4, assuming the return remains constant over 
% the remaining months
n = 4;
[ann_return] = compute_return(X_OS, d_star, u_star, l, c_bar, SIGMA, f, n);
% Theoretical return over a year
value = evaluate_mu(d_star, u_star, c_bar, theta, l, SIGMA, f);

% Print of the results
fprintf('===Results===\n')
fprintf('Probabilities and sum [%.6f, %.6f, %.6f]\n', p_pls,  p_mns, p_pls + p_mns)
fprintf('Expected theorical result over 1 year %.6f \n', value)
fprintf('Actual transaction cost normalized %.6f\n', c_bar)
fprintf('Actual result over 12 month %.6f\n', ann_return)

%% Question D
fprintf('=================================== Question D ===================================\n');

% Estimation of the optimal leverage according to the theory framework
f_max = 100;
[opt_lev] = optimalLeverage(SIGMA, theta, c_bar, l, f_max);
% Analysis with different values of the leverage
f_vector = [1, 2, 5, 10, 15, opt_lev];
[rtn, mu_vector] = run_leverage(X_OS, SIGMA, theta, c_bar, l, n, f_vector, opt_lev);
% Print of the results
fprintf('Optimal leverage: %.5f\n', opt_lev);
fprintf('Return with a leverage of %.1f: %.5f\n', 1, rtn(1,1));
fprintf('Return with a leverage of %.1f: %.5f\n', 2, rtn(2,1));
fprintf('Return with a leverage of %.1f: %.5f\n', 5, rtn(3,1));
fprintf('Return with a leverage of %.5f: %.5f\n', opt_lev, rtn(4,1))

%% In this section the confidence intervals for different values of the leverage are computed assuming a constant stop-loss
% Within the loop: computation of the optimal bands, evaluation of μ, assessment 
% of confidence intervals, and plotting of the results

tic
f_vector = [1,2,5, opt_lev];
for i=1:length(f_vector)
    [u_star, d_star] = bands(c_bar, l, SIGMA, theta, f_vector(i));
    value = evaluate_mu(d_star, u_star, c_bar, theta, l, SIGMA, f_vector(i));
    [ci_d, ci_u, ci_mu] = confidenceIntervalAdv(sigma_hat_i, k_hat_i, l, expected_C, f_vector(i));
    fprintf('===Leverage: [%.5f]===\n', f_vector(i));
    fprintf('\n===Values of d,u,mu===\n')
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
xlabel('Time');
ylabel('Log-price process');
legend('OU process','stop losses');
grid on


%% Print of the final matrix
T = array2table(matrix, ...
    'VariableNames', {'l', 'f', 'd_star', 'u_star', 'T_trade', 'mu_lev', 'ann_return'});
disp(T)

