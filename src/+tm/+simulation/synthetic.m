function provider = synthetic()
% Linear illustrative model with a zero-input, zero-state baseline.
provider = struct('id',"synthetic-v1",'linearZeroState',true,'run',@simulate);
end

function r = simulate(material,t,p,c,initial)
g = tm.simulation.validateInputs(material,t,p,c);
assert(isempty(initial),'The synthetic provider supports empty initial conditions only.');
index = find(string(c.materials)==string(material),1);
gain = 1+0.23*(index-1);
tau = 12+4*(index-1);
q = zeros(size(p));
for k = 2:numel(t)
    dt = t(k)-t(k-1);
    weight = -expm1(-dt/tau);
    q(k,:) = (1-weight)*q(k-1,:)+weight*(p(k-1,:)+p(k,:))/2;
end
h = c.heaters;
phi = deg2rad(h(:,1)).';
mid = mean(h(:,3:4),2).';
width = (h(:,4)-h(:,3)).';
z = g.xyz(:,3);
theta = g.theta;
axialWeight = exp(-0.5*((z-mid)./(0.12*c.length+width/2)).^2);
coverage = h(:,2).'/360;
first = sincBase(coverage);
second = sincBase(2*coverage);
radialWeight = axialWeight.*(1+0.40*first.*cos(theta-phi)+0.26*second.*cos(2*(theta-phi)));
radial = gain*2e-7*radialWeight*q.';
dx = gain*4e-8*(axialWeight.*first.*cos(phi))*q.';
dy = gain*4e-8*(axialWeight.*first.*sin(phi))*q.';
bounds = tm.geometry.axialBounds(c);
dz = gain*2e-7*((z-bounds(1))/c.length).*(axialWeight*q.');
r = struct('time',t,'ids',g.ids,'xyz',g.xyz,'plane',g.plane,'frame',"global", ...
    'units',struct('length',"m",'time',"s",'temperature',"K"));
r.u = permute(cat(3,dx+cos(theta).*radial,dy+sin(theta).*radial,dz),[1 3 2]);
r.temperature = 293.15+0.06*radialWeight*q.';
end

function y = sincBase(x)
y = sin(pi*x)./(pi*x);
end
