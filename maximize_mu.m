function [d_vals, u_vals] = maximize_mu(c_vals, l, sigma, theta, f)

        % === this function returns the optimal trading bands for a vector of
        % transaction costs ===
        
        % erfid and mu definition
        erfid = @(x, y) erfi(x./sqrt(2)) - erfi(y./sqrt(2));
        mu = @(d, u, c) (2/(theta*pi))*((log(1+f*(exp(sigma*(u - d - c))-1)) ./ erfid(u, d)) + ((log(1+f*(exp(sigma*(l - d - c))-1)) ./ erfid(d, l))));

        % preallocation
        d_vals = zeros(size(c_vals));
        u_vals = zeros(size(c_vals));
        mu_vals = zeros(size(c_vals));
        
        % maximization loop
        for i = 1:length(c_vals)
            c = c_vals(i);
        
            % function to maximize (fmincon minimize)
            obj = @(x) -mu(x(1), x(2), c);   % x(1) = d, x(2) = u
        
            % compatible upper and lower bound
            lb = [l + 0.01, l+c];
            ub = [0.6, 3];
        
            % non linear constraints: u - d > c ; d > l
            nonlcon = @(x) deal([c - (x(2) - x(1)); l - x(1);x(1) - x(2)] , []);
        
            % initial guess
            x0 = [-0.5, 0.5];
        
            % fmincon options
            opts = optimoptions('fmincon', 'Display', 'off', ...
                'Algorithm', 'interior-point', ...
                'MaxIterations', 500, ...
                'OptimalityTolerance', 1e-8);
        
            try
                [xopt, fval] = fmincon(obj, x0, [], [], [], [], lb, ub, nonlcon, opts);
                d_vals(i) = xopt(1);
                u_vals(i) = xopt(2);
                mu_vals(i) = fval;
            catch
                d_vals(i) = NaN;
                u_vals(i) = NaN;
                mu_vals(i) = NaN;
            end
        end
        
end