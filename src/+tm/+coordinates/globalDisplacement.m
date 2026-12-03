function u = globalDisplacement(r,k)
u = r.u(:,:,k);
if strcmp(r.frame,'local')
    for p = 1:size(u,1)
        u(p,:) = (r.rotation(:,:,p)*u(p,:).').';
    end
end
end
