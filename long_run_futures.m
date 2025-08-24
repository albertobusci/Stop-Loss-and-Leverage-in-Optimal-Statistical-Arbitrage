function [X_OS, value, ann_return] = long_run_futures(Rt_OS_Filtered, eta_hat, theta, SIGMA, u_star, d_star, l, c_bar, f, n)

    % === This function returns the X_OS, empirical and theoretical return
    % given a stop loss and a leverage ===

    X_OS = (table2array(Rt_OS_Filtered(:,2)) - eta_hat) / SIGMA;
    plot_XOS(X_OS,d_star, u_star, l)
    erfid = @(x, y) erfi(x./sqrt(2)) - erfi(y./sqrt(2));
    p_pls = erfid(d_star, l)/erfid(u_star,l);
    p_mns = erfid(u_star, d_star)/erfid(u_star,l);
    c_max = p_pls*(u_star - l) - (d_star - l);

    value = evaluate_mu(d_star, u_star, c_bar, theta, l, SIGMA, f);
    [ann_return] = compute_return(X_OS, d_star, u_star, l, c_bar, SIGMA, f, n);

    
    fprintf('Expected theorical result over 1 year %.6f \n', value)
    fprintf('Actual transaction cost normalized %.6f\n', c_bar)
    fprintf('Actual result over 12 month %.6f\n', ann_return)
    fprintf('Maximum transaction cost normalized %.6f\n', c_max)
    
 
end