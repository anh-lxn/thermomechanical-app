function power = normalize(power,target)
validateattributes(power,{'numeric'},{'real','finite','nonnegative','2d'});
validateattributes(target,{'numeric'},{'real','finite','nonnegative','scalar'});
peak = max(sum(power,2));
if isequal(peak,target)
    return
end
assert(isfinite(peak),'Total heating power must be finite.');
if target == 0
    power(:) = 0;
elseif peak > 0
    power = (power/peak)*target;
else
    error('Cannot normalize a zero distribution to positive power.');
end
end
