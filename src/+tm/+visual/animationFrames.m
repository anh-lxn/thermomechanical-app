function frames = animationFrames(t,first,last,step)
%ANIMATIONFRAMES Pick native samples at or after each requested time step.
frames = first;
for k = first+1:last
    elapsed = t(k)-t(frames(end));
    tol = 8*eps(max(abs(t(k)),abs(t(frames(end)))));
    if elapsed+tol>=step || k==last
        frames(end+1) = k;
    end
end
end
