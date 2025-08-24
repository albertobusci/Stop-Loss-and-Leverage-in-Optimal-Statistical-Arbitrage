function [ann_return_vector, u_star, d_star, mu_lev_stop_loss, trade_time] = run_stop_loss(X_OS, c_bar, SIGMA, theta, n, f)

    % === This function compute the return varying the stop loss, for a
    % fixed leverage f ===

    l_vector = [-1.282, -1.645, -1.96, -2.326];
    ann_return_vector = zeros(length(l_vector), 1);
    trade_time = zeros(length(l_vector), 1);
    mu_lev_stop_loss = zeros(length(l_vector), 1);
    
    for i=1:length(l_vector)
        [u_star(i), d_star(i), ~] = bands(c_bar, l_vector(i), SIGMA, theta, f);
        ann_return_vector(i) = compute_return(X_OS, d_star(i), u_star(i), l_vector(i), c_bar, SIGMA, f, n);
        mu_lev_stop_loss(i) = evaluate_mu(d_star(i), u_star(i), c_bar, theta, l_vector(i), SIGMA, f);
        trade_time(i) = exp_time(d_star(i), u_star(i), l_vector(i));

    end
end