function bounds = axialBounds(c)
%AXIALBOUNDS Pipe end coordinates; legacy cases start at zero.
bounds = [0 c.length];
if isfield(c,'centeredAxial') && c.centeredAxial
    bounds = [-c.length/2 c.length/2];
end
end
