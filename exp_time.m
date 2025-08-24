function [time] = exp_time(d, u, l)
    
    
    erfid = @(x, y) erfi(x./sqrt(2)) - erfi(y./sqrt(2));
    time = pi*(erfid(d, l)*erfid(u,d)/erfid(u, l));

end