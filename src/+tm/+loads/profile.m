function shape = profile(t,kind)
if numel(t)==1
    phase = 1;
else
    phase = (t-t(1))/(t(end)-t(1));
end
switch lower(string(kind))
    case "constant", shape = ones(size(t));
    case "ramp", shape = phase;
    case "pulse", shape = double(phase<=0.5 | numel(t)==1);
    otherwise, error('Unknown excitation.');
end
end
