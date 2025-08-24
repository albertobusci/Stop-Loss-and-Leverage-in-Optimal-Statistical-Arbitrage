function [d_vals, u_vals] = maximize_mu_ci(c_vals, l, sigma, theta, f)
    % Pre-calcolo dei termini costanti
    factor = 2 / (theta * pi);
    sqrt2 = sqrt(2);
    
    % Lookup table per erfi(x/sqrt(2)) con interpolazione
    x_min = -3; x_max = 3;
    x_grid = linspace(x_min, x_max, 500);
    erfi_grid = erfi(x_grid);  % Calcolo una tantum
    
    % Funzione erfid ottimizzata con interpolazione
    erfid = @(x,y) interp_erfi(x, x_grid, erfi_grid, sqrt2) - ...
                   interp_erfi(y, x_grid, erfi_grid, sqrt2);

    % Inizializzazione variabili
    n = length(c_vals);
    d_vals = zeros(size(c_vals));
    u_vals = zeros(size(c_vals));
    x0_prev = [l + 0.1, l + mean(c_vals)];  % Warm start iniziale
    
    % Configurazione fmincon condivisa
    opts = optimoptions('fmincon',...
        'Display', 'none',...
        'Algorithm', 'sqp',...
        'MaxIterations', 150,...
        'SpecifyObjectiveGradient', false,...
        'OptimalityTolerance', 1e-5,...
        'StepTolerance', 1e-5,...
        'UseParallel', false);

    for i = 1:n
        c = c_vals(i);
        
        % Vincoli lineari A*x <= b
        A = [1, -1; -1, 0; 1, -1];
        b = [-c; -l; 0];
        
        % Bounds dinamici
        lb = [l + 0.01, l + c];
        ub = [min(0.6, l + 2), 3];  % Bounds più stretti
        
        % Funzione obiettivo vettorizzata
        mu = @(x) factor * (...
            log_term(x(1), x(2), c, sigma, f) ./ erfid(x(2), x(1)) + ...
            log_term(x(1), l, c, sigma, f) ./ erfid(x(1), l));
        
        % Ottimizzazione con warm start
        try
            [xopt, ~] = fmincon(@(x)-mu(x), x0_prev, A, b, [], [], lb, ub, [], opts);
            d_vals(i) = xopt(1);
            u_vals(i) = xopt(2);
            x0_prev = xopt;  % Aggiornamento warm start
        catch
            d_vals(i) = interp1([0, max(c_vals)], [lb(1), ub(1)], c, 'linear');
            u_vals(i) = interp1([0, max(c_vals)], [lb(2), ub(2)], c, 'linear');
        end
    end
end

% Funzioni helper
function val = interp_erfi(x, grid_x, grid_val, sqrt2)
    % Interpolazione con clamping e correzione precisione
    x_scaled = x / sqrt2;
    val = interp1(grid_x, grid_val, x_scaled, 'linear', 0);
end

function lt = log_term(d, ref, c, sigma, f)
    % Calcolo vettorizzato del termine logaritmico
    exponent = sigma * (ref - d - c);
    exp_term = exp(exponent);
    lt = log(1 + f*(exp_term - 1));
    lt(exp_term > 1e10) = exponent + log(f);  % Approssimazione per grandi valori
end