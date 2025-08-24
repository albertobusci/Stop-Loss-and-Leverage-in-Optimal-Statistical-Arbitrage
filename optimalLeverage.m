function [opt_lev] = optimalLeverage(SIGMA, theta, c, l, max_leverage)

    % === this function return the optimal leverage given a stop loss l and
    % a transaction cost ===

    erfid = @(x, y) erfi(x / sqrt(2)) - erfi(y / sqrt(2));  
    
    %  p^+ and p^- definition 
    p_plus = @(d, u) erfid(d, l) / erfid(u, l);
    p_minus = @(d, u) 1 - p_plus(d, u);
    
    %  v^+ and v^- payoffs
    v_plus = @(d, u) exp(SIGMA * (u - d - c)) - 1;
    v_minus = @(d, u) exp(SIGMA * (l - d - c)) - 1;
    
    % fair probability q^+ 
    q_plus = @(d, u) v_minus(d, u) / (v_minus(d, u) - v_plus(d, u));
    
    % optimal leverage f^* 
    f_star = @(d, u) -(p_plus(d, u) / v_minus(d, u) + p_minus(d, u) / v_plus(d, u));
    
    % mu definition
    mu = @(d, u) (2 / (theta * pi)) * ( ...
        log(1 + f_star(d, u) * v_plus(d, u)) / erfid(u, d) + ...
        log(1 + f_star(d, u) * v_minus(d, u)) / erfid(d, l) ...
    );
    
    % constraints for u and d
    % - l < d < 0 
    % - u > 0 
    % - u - d > c 
    lb = [l + 0.01, l+c];
    ub = [0.6, 3];

    
    % function to maximize (fmincon minimize)
    objective = @(x) -mu(x(1), x(2));
    
    x0 = [-0.5, 0.5];  % starting point
    
    options = optimoptions('fmincon', 'Display', 'off');
    [opt_du, ~] = fmincon(objective, x0, [], [], [], [], lb, ub, [], options);
    
    % extraction of the optimal u* and d*
    opt_d = opt_du(1);
    opt_u = opt_du(2);
    
    % Calcola of the optimal leverage for u* and d*
    opt_f_star = f_star(opt_d, opt_u);
    
    % constraint for the maximum leverage allowed by the broker 
    opt_lev = min(opt_f_star, max_leverage);
    
end