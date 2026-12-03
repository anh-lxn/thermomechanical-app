function [outputs,preview,power] = demoOutputTables(pointsFile)
%DEMOOUTPUTTABLES Three fictional material outputs in the solver's format.
root = fileparts(fileparts(mfilename('fullpath')));
addpath(root,fullfile(root,'src'));
if nargin==0
    pointsFile = fullfile(root,'remote_points.csv');
end
c = tm.io.readRemotePoints(pointsFile,tm.geometry.defaults());
g = tm.geometry.build(c);
rp = g.remotePoints.names(:,5).';
sens = g.remotePoints.names(:,2).';
t = (0:5:100).';
n = numel(rp);
power = zeros(numel(t),size(c.heaters,1));
power(:,1) = min(3*t,210);
names = ["dof:temperature,sens:"+sens, "dof:x,rp:"+rp, ...
    "dof:y,rp:"+rp, "dof:z,rp:"+rp, "dof:Rx,rp:"+rp, ...
    "dof:Ry,rp:"+rp, "dof:Rz,rp:"+rp];
for j = 1:numel(c.materials)
    a = min(t/5,14)*j;
    data = [293.15+a*ones(1,n), a*2e-5*cos(g.theta).', ...
        a*2e-5*sin(g.theta).', a*1e-5*ones(1,n), ...
        a*1e-5*ones(1,n), a*2e-5*ones(1,n), a*3e-5*ones(1,n)];
    outputs.(c.materials(j)) = array2timetable(data, ...
        'RowTimes',seconds(t),'VariableNames',cellstr(names));
end
preview = outputs.(c.materials(1))(:,1+(0:6)*n);
end
