function [rtn, mu_vector] = run_leverage(X_OS, SIGMA, theta, c_bar, l, n, f, opt_lev)

    % === This function compute the theoretical and empirical return in the
    % OS dataset varying the leverage for a given stoploss ===

    mu_vector = zeros(length(f),1);
    rtn = zeros(length(f),1);
    u_star_vec=zeros(length(f),1);
    d_star_vec=zeros(length(f),1);
    
    for j=1:length(f)
        [u_star_lev, d_star_lev] = bands(c_bar, l, SIGMA, theta, f(j));
        u_star_vec(j)=u_star_lev; d_star_vec(j)=d_star_lev;
        mu_vector(j) = evaluate_mu(d_star_vec(j), u_star_vec(j), c_bar, theta, l, SIGMA, f(j))*100;
        rtn(j) = compute_return(X_OS, d_star_vec(j), u_star_vec(j), l, c_bar, SIGMA, f(j), n);
    end
    plot_leverageVsreturns(f, rtn, opt_lev, mu_vector);

end