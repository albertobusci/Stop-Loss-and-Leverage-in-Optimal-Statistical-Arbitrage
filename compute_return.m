function [rtn] = compute_return(X_OS, d_star, u_star, l, c, SIGMA, f, n)
    
    % === this function compute the OS return of the trading strategy,
    % given a stop loss l, a leverage f and a trasaction cost c

    flag_long = false;    % not in a trade
    flag_short = false;    % not in a short trade
    wlt = 1; 
    w_0 = 1;               % initial wealth
    v_pls_L = exp(SIGMA*(u_star - d_star - 2*c)) - 1;
    v_mns_L = exp(SIGMA*(l - d_star - 2*c)) - 1;
    v_pls_S = exp(SIGMA*(-u_star + d_star - 2*c)) - 1;
    v_mns_S = exp(SIGMA*(-l + d_star - 2*c)) - 1;
    
    for i=2:length(X_OS)

        % === Long ===
        
        % condition to enter in a long trade
        if X_OS(i) >= d_star && flag_long == false && X_OS(i-1)< d_star && X_OS(i-1)>l
           flag_long = true;
        end
        % condition to exit from a long trade with profit
        if X_OS(i) >= u_star && flag_long == true && X_OS(i-1)<u_star
           wlt = wlt*(1+f*v_pls_L);   
           flag_long = false;
        end
        % condition to exit from a long trade touching the stop loss
        if X_OS(i) <= l && flag_long == true
           wlt = wlt*(1+f*v_mns_L); 
           flag_long = false;
        end

        % === Short ===
        
        % condition to enter in a short trade
        if X_OS(i) <= -d_star && flag_short == false && X_OS(i-1) > -d_star && X_OS(i-1)<-l
           flag_short = true;
        end

        % condition to exit from a short trade with profit
        if X_OS(i) <= -u_star && flag_short == true && X_OS(i-1)>-u_star
           wlt = wlt*(1+f*v_mns_S);
           flag_short = false;
        end

        % condition to exit from a short trade touching the stop loss
        if X_OS(i) >= -l && flag_short == true
           wlt = wlt*(1+f*v_pls_S); 
           flag_short = false;
        end
    end
   rtn = n*log(wlt/w_0);   % annualization of the return
end

