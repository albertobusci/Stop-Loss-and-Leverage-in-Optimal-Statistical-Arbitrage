function plot_leverageVsreturns(f, rtn, opt_lev, mu_vector)

    % === Visualizes empirical and theoretical returns versus leverage ===

    % === Plot Empirical Returns ===
    figure;
    h1 = plot(f, rtn * 100, '-o', 'LineWidth', 1.8, 'MarkerSize', 6, ...
              'Color', [0.2 0.4 0.7]);  % Empirical returns in %

    hold on;

    % Highlight standard leverage levels with dashed black lines
    h2(1) = xline(1, '--k', 'LineWidth', 1);
    h2(2) = xline(2, '--k', 'LineWidth', 1);
    h2(3) = xline(5, '--k', 'LineWidth', 1);

    % Mark optimal leverage with a solid red line
    h3 = xline(opt_lev, '-', 'LineWidth', 2, 'Color', 'r');

    % Add zero-return line (optional, not included in legend)
    yline(0, '--k', 'LineWidth', 0.8);

    % Add labels and legend
    xlabel('Leverage Level (f)', 'FontSize', 12);
    ylabel('Empirical OS Return (%)', 'FontSize', 12);
    title('Empirical Out-of-Sample Returns vs Leverage', 'FontSize', 14);
    legend([h1, h2(1), h3], ...
           {'Empirical Return', 'Standard Leverages (1,2,5)', 'Optimal Leverage'}, ...
           'Location', 'southeast');
    grid on;
    box on;


    % === Plot Theoretical Returns ===
    figure;
    h4 = plot(f, mu_vector, '-s', 'LineWidth', 1.8, 'MarkerSize', 6, ...
              'Color', [0.1 0.6 0.3]);  % Theoretical returns

    hold on;

    % Highlight standard leverage levels
    h5(1) = xline(1, '--k', 'LineWidth', 1);
    h5(2) = xline(2, '--k', 'LineWidth', 1);
    h5(3) = xline(5, '--k', 'LineWidth', 1);

    % Mark optimal leverage
    h6 = xline(opt_lev, '-', 'LineWidth', 2, 'Color', 'r');

    % Add zero-return line
    yline(0, '--k', 'LineWidth', 0.8);

    % Add labels and legend
    xlabel('Leverage Level (f)', 'FontSize', 12);
    ylabel('Theoretical Return (%)', 'FontSize', 12);
    title('Theoretical Returns vs Leverage', 'FontSize', 14);
    legend([h4, h5(1), h6], ...
           {'Theoretical Return', 'Standard Leverages (1,2,5)', 'Optimal Leverage'}, ...
           'Location', 'southeast');
    grid on;
    box on;

end
