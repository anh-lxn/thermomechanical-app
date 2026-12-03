function [isSteady,span] = steadyTail(results,plane,tolerance,window)
%STEADYTAIL Check the component-wise range over the final sampled window.
isSteady = false;
span = NaN;
if isempty(results) || any(cellfun(@(r) numel(r.time)<window,results))
    return
end
span = 0;
for j = 1:numel(results)
    r = results{j};
    use = r.plane==plane;
    if ~any(use)
        span = NaN;
        return
    end
    samples = zeros(nnz(use),3,window);
    for k = 1:window
        u = tm.coordinates.globalDisplacement(r,numel(r.time)-window+k);
        samples(:,:,k) = u(use,:);
    end
    span = max(span,max(max(samples,[],3)-min(samples,[],3),[],'all'));
end
isSteady = span<=tolerance;
end
