function plot_c_histogram(C, SIGMA)

    % === this function plots the distribution of the transaction costs ===

    edges = 0:0.0028:0.45;
    figure;
    histogram(C./SIGMA, edges, ...
              'Normalization','probability', ... 
              'FaceColor',[0.2 0.6 0.8], ...
              'EdgeColor',[0.1 0.3 0.4]);
end