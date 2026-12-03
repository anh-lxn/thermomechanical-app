function w = distribution(config,kind,selected,custom)
% Distribution weights. Heater indices are one-based.
h = config.heaters;
n = size(h,1);
selected = unique(selected(:),'stable');
assert(~isempty(selected) && all(ismember(selected,1:n)),'Select at least one valid heater.');
delta = mod(h(:,1)-h(selected(1),1)+180,360)-180;
span = h(:,4)-h(:,3);
dz = mean(h(:,3:4),2)-mean(h(selected(1),3:4));
distance = hypot(delta/45,dz/max(span(selected(1))/2,eps));
w = zeros(1,n);
switch string(kind)
    case "Uniform", w(:) = 1;
    case "Single active", w(selected(1)) = 1;
    case "Multiple active", w(selected) = 1;
    case "Local hotspot", w = max(0,1-distance.'/2);
    case "Linear gradient", w = linspace(1,2,n);
    case "Asymmetric", w = (1+0.8*cosd(delta)).';
    case "Gaussian", w = exp(-distance.'.^2/2);
    case "Random", w = rand(1,n);
    case "Custom", w = reshape(custom,1,[]);
    otherwise, error('Unknown distribution.');
end
validateattributes(w,{'numeric'},{'real','finite','nonnegative','numel',n});
end
