function plot_BANDSvsCOST(c_vals, d_vals, u_vals, c_bar, ~, ~, flag)
       
    % === this function plots the optimal trading bands values with respect
    % to the transaction costs vector ===

    % plot along the possible transaction costs

    if flag==1
        figure;
        plot(c_vals, -d_vals, 'r-', 'LineWidth', 1.5); hold on;
        plot(c_vals, u_vals, 'b--', 'LineWidth', 1.5);
        xlabel('Transaction cost c (in \Sigma units)');
        ylabel('Optimal trading bands');
        legend('|d^*|','u^*','Location','NorthWest');
        title('Figure 3 – Optimal bands vs. transaction cost');
        grid on;
    end
    
    % plot along the possible transaction costs highlighting the optimal
    % trading bands with respect to the c_bar

    if flag==2
        figure;
        plot(c_vals, -d_vals, 'r-', 'LineWidth', 1.5); hold on;
        plot(c_vals, u_vals, 'b--', 'LineWidth', 1.5); hold on;

        % interolate the d and u at c_bar
        d_star = interp1(c_vals, d_vals, c_bar);
        u_star = interp1(c_vals, u_vals, c_bar);

        xline(c_bar, 'green--', 'LineWidth', 1.5); hold on;
        x = [c_bar,   c_bar];
        y = [-d_star, u_star];
        hold on
        plot(x, y, 'o', 'MarkerEdgeColor','c','MarkerFaceColor','c','LineWidth',1.5);
        xlabel('Transaction cost c (in \Sigma units)');
        ylabel('Optimal trading bands');
        legend('|d^*|','u^*','Location','NorthWest');
        title('Figure 3 – Optimal bands vs. transaction cost');
        grid on;
   
    end
end