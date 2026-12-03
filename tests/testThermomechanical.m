function tests = testThermomechanical()
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'src'));
testCase.TestData.config = tm.geometry.defaults();
testCase.TestData.provider = tm.simulation.synthetic();
testCase.TestData.root = root;
end

function testOutputTimetables(t)
root = t.TestData.root;
addpath(fullfile(root,'examples'));
[outputs,preview,power] = demoOutputTables();
verifySize(t,outputs.Aster,[21 1008]);
verifySize(t,preview,[21 7]);
outputs.Aster = outputs.Aster(:,end:-1:1);
c = tm.io.readRemotePoints(fullfile(root,'remote_points.csv'),t.TestData.config);
[p,caseData] = tm.simulation.timetableProvider(outputs,c, ...
    struct('length',"m",'temperature',"K",'angle',"rad"),power);
[~,results] = tm.simulation.runCase(caseData,p);
verifyEqual(t,results{1}.temperature(1,1:3),[293.15 294.15 295.15],'AbsTol',1e-12);
verifyEqual(t,results{1}.u(1,3,3),2e-5,'AbsTol',1e-14);
verifyEqual(t,results{1}.rotations(1,3,3),6e-5,'AbsTol',1e-14);
verifyTrue(t,tm.analysis.steadyTail(results,1,1e-8,4));
drifting = results{1};
drifting.u(1,2,end) = drifting.u(1,2,end)+2e-8;
verifyFalse(t,tm.analysis.steadyTail({drifting},1,1e-8,4));
verifyFalse(t,tm.analysis.steadyTail({drifting},1,1e-8,22));
for plane = 1:numel(c.z)
    for component = 1:5
        [history,ids] = tm.analysis.pointHistory(results{1},plane,component);
        verifySize(t,history,[21 12]);
        verifyEqual(t,ids,results{1}.ids(results{1}.plane==plane));
    end
end
verifyEqual(t,tm.analysis.pointHistory(results{1},12,4), ...
    (2e-5*min(results{1}.time/5,14))*ones(1,12),'AbsTol',1e-14);
verifyEqual(t,tm.analysis.pointHistory(results{1},12,5),zeros(21,12),'AbsTol',1e-14);
mapping.materials = ["Material 1","Material 2","Material 3"];
mapping.models = {@(~,~,~,~) outputs.Cinder,@(~,~,~,~) outputs.Aster,@(~,~,~,~) outputs.Boreal};
live = tm.simulation.materialProvider(mapping);
c.materials = live.materials;
caseData.config = c;
caseData.materials = c.materials;
[~,mapped] = tm.simulation.runCase(caseData,live);
verifyEqual(t,mapped{1}.temperature,results{3}.temperature);
verifyEqual(t,mapped{2}.temperature,results{1}.temperature);
verifyEqual(t,mapped{3}.temperature,results{2}.temperature);
g = tm.geometry.build(c);
drift = tm.simulation.driftResult(results{1},g,10,@renamedDrift);
verifyEqual(t,drift.time,(10:5:100).');
verifyEqual(t,drift.u,results{1}.u(:,:,3:end));
verifyEqual(t,drift.columnMap.InputName, ...
    reshape(string(results{1}.outputTimetable.Properties.VariableNames),[],1));
verifyEqual(t,drift.columnMap.OutputName(1),"Processed1");
verifyEqual(t,drift.outputTimetable{:,:},results{1}.outputTimetable{3:end,:});
verifyTrue(t,throws(@() tm.simulation.driftResult(results{1},g,0,@(~,tt) tt(:,2:end))));
end

function out = renamedDrift(waiver,tt)
out = tt(tt.Properties.RowTimes>=seconds(waiver),:);
out.Properties.VariableNames = cellstr(compose("Processed%d",1:width(out)));
end

function testStandaloneCaseFolders(t)
folder = tempname;
mkdir(folder);
cleanup = onCleanup(@() rmdir(folder,'s'));
valid = fullfile(folder,'Load Case 1');
missing = fullfile(folder,'Load Case 2');
mkdir(valid);
mkdir(missing);
root = t.TestData.root;
addpath(fullfile(root,'examples'));
[outputs,~,power] = demoOutputTables();
drifts = outputs; % A fixture for the file contract, not physical drift.
waiverSeconds = 10;
save(fullfile(valid,'results.mat'),'outputs','drifts','power','waiverSeconds');
c = tm.io.readRemotePoints(fullfile(root,'remote_points.csv'),t.TestData.config);
[entries,provider] = tm.io.listStudyCases(folder,c);
verifyNumElements(t,entries,2);
units = struct('length',"m",'temperature',"K",'angle',"rad");
entry = entries([entries.name]=="Load Case 1");
loaded = tm.io.readStudyCase(entry,units);
[result,names] = tm.simulation.cached(loaded,provider);
verifyEqual(t,names,["Aster","Boreal","Cinder"]);
verifyEqual(t,numel(result),3);
verifyEqual(t,result{1}.storedDrift.u,result{1}.u);
verifyEqual(t,loaded.storedWaiver,10);
empty = entries([entries.name]=="Load Case 2");
verifyTrue(t,throws(@() tm.io.readStudyCase(empty,units)));
save(fullfile(missing,'results.mat'),'outputs');
verifyTrue(t,throws(@() tm.io.readStudyCase(empty,units)));
end

function testAnimationFrames(t)
time = [0;1;2.5;4;6;7];
verifyEqual(t,tm.visual.animationFrames(time,1,6,0),1:6);
verifyEqual(t,tm.visual.animationFrames(time,1,5,3),[1 4 5]);
verifyEqual(t,tm.visual.animationFrames(time,2,6,2),[2 4 5 6]);
verifyEqual(t,tm.visual.animationFrames(time,1,1,3),1);
end

function testSectionDoesNotAccumulateFrames(t)
c = t.TestData.config;
f = figure('Visible','off');
cleanup = onCleanup(@() delete(f));
ax = axes(f);
r = reference(t);
opts = struct('vectors',true,'numbers',false,'axes',true,'point',1);
tm.visual.section(ax,c,{r},"Aster",[0 .4 .7],1,1,1,opts,0.5);
first = findall(ax,'Tag','tm-section-frame');
verifyNumElements(t,first,5);
tm.visual.section(ax,c,{r},"Aster",[0 .4 .7],1,1,20,opts,0.5);
verifyFalse(t,any(isgraphics(first)));
verifyNumElements(t,findall(ax,'Tag','tm-section-frame'),5);
end

function testBundledRemotePoints(t)
file = fullfile(t.TestData.root,'remote_points.csv');
g = tm.geometry.build(tm.io.readRemotePoints(file,t.TestData.config));
verifySize(t,g.xyz,[144 3]);
verifyEqual(t,accumarray(g.plane,1),12*ones(12,1));
verifyEqual(t,unique(g.xyz(:,3)).', ...
    [-295.3125 -255.9375 -216.5625 -177.1875 -118.125 -39.375 ...
      28.75 86.25 140 190 240 290]/1000,'AbsTol',1e-14);
verifyEqual(t,g.remotePoints.names(1,3:5), ...
    ["NS_Z1_z295_r410_p0","RP_Z1_z295_r410_p0","RP_OUT_Z1_z295_r410_p0"]);
end

function testRemotePointCSV(t)
file = [tempname '.csv'];
cleanup = onCleanup(@() delete(file));
fid = fopen(file,'wt');
fprintf(fid,['Coordinate_Name;Coordinate_ADPL_Name;Named_Selection;' ...
    'Remote_Point_Name;Remote_Point_ADPL_Name;Phi_deg;Radius_mm;X_mm;Y_mm;Z_mm\n']);
fprintf(fid,'COS_A;T_OUT_A;NS_A;RP_A;RP_OUT_A;90;410;0;410;-295,3125\n');
fprintf(fid,'COS_Z1_z295_r410_p0;T_OUT_Z1_z295_r410_p0;NS_B;RP_B;RP_OUT_Z1_z295_r410_p0;0;410;410;0;-295,3125\n');
fprintf(fid,'COS_C;T_OUT_C;NS_C;RP_C;RP_OUT_C;180;410;-410;0;-295,3125\n');
fclose(fid);
g = tm.geometry.build(tm.io.readRemotePoints(file,t.TestData.config));
verifyEqual(t,g.xyz(1,:),[0.410 0 -0.2953125],'AbsTol',1e-14);
verifyEqual(t,g.remotePoints.names(1,5),"RP_OUT_Z1_z295_r410_p0");
verifyEqual(t,g.remotePoints.sourceRow,[2;1;3]);
end

function testPipeSegments(t)
c = t.TestData.config;
s = tm.geometry.pipeSegments(c);
verifyEqual(t,nnz(s(:,4)<=0),8);
verifyEqual(t,nnz(s(:,3)==0),4);
arc = s(s(:,5)==1,:);
verifyEqual(t,nnz(s(:,3)==0.115 & s(:,5)==0),4);
verifySize(t,arc,[45 5]);
verifyEqual(t,accumarray(findgroups(arc(:,3)),1),9*ones(5,1));
verifyEqual(t,accumarray(findgroups(arc(:,1)),1),5*ones(9,1));
edges = [min(arc(:,1)) max(arc(:,2))];
verifyEqual(t,c.innerDiameter/2*cosd(edges),[-0.260 -0.260],'AbsTol',1e-14);
area = c.innerDiameter/2*deg2rad(arc(:,2)-arc(:,1)).*(arc(:,4)-arc(:,3));
verifyEqual(t,area,repmat(mean(area),45,1),'AbsTol',1e-14);
end

function testNamedHeatLoads(t)
c = t.TestData.config;
verifySize(t,c.heaters,[61 4]);
verifyEqual(t,c.heaterNames([1 2 3 4 16 17 61]), ...
    ["HL_Z1_S1","HL_Z1_S2","HL_Z1_S3","HL_Z1_S4","HL_Z4_S4","HL_HEAT_R01_C01","HL_HEAT_R05_C09"]);
verifyEqual(t,c.heaters(1:4,1),[315;45;135;225]);
verifyEqual(t,c.heaters(1,3:4),[-0.315 -0.115],'AbsTol',1e-14);
verifyEqual(t,c.heaters(16,3:4),[0.115 0.315],'AbsTol',1e-14);
verifyEqual(t,numel(unique(c.heaterNames)),61);
patch = c.heaters(17:end,:);
verifyTrue(t,all(diff(reshape(sind(patch(:,1)),9,5),1,1)>0,'all'));
verifyEqual(t,patch(1,3),0.115,'AbsTol',1e-14);
verifyEqual(t,patch(end,4),0.315,'AbsTol',1e-14);
end

function testAxialOrigin(t)
c = t.TestData.config;
verifyEqual(t,tm.geometry.axialBounds(c),[-0.315 0.315],'AbsTol',1e-14);
g = tm.geometry.build(c);
verifyEqual(t,unique(g.xyz(:,3)).',[-0.21 -0.105 0 0.105 0.21]);
c = rmfield(c,'centeredAxial');
c.z = c.z + c.length/2;
c.heaters(:,3:4) = c.heaters(:,3:4) + c.length/2;
verifyEqual(t,tm.geometry.axialBounds(c),[0 0.63]);
tm.geometry.build(c);
end

function testGeometry(t)
c = t.TestData.config;
c.z = [0.12 0.21];
c.angles = {[180 -90 0 90],[180 15 78]};
g = tm.geometry.build(c);
verifyEqual(t,size(g.xyz),[7 3]);
verifyEqual(t,g.plane,[1;1;1;1;2;2;2]);
verifyEqual(t,g.theta(1:4),[0;pi/2;pi;3*pi/2],'AbsTol',1e-14);
verifyEqual(t,vecnorm(g.xyz(:,1:2),2,2),repmat(c.innerDiameter/2,7,1),'AbsTol',1e-14);
verifyEqual(t,g.xyz(5:end,3),repmat(.21,3,1));
end

function testTransformsAndReconstruction(t)
r = reference(t);
n = numel(r.ids);
r.frame = "local";
r.u = repmat([1 2 3],n,1);
r.rotation = repmat([0 -1 0;1 0 0;0 0 1],1,1,n);
tm.simulation.validateResult(r,r.time,tm.geometry.build(t.TestData.config));
u = tm.coordinates.globalDisplacement(r,1);
verifyEqual(t,u,repmat([-2 1 3],n,1));
verifyEqual(t,tm.coordinates.cylindrical(r.xyz(1,:),u(1,:)),[-2 1 3],'AbsTol',1e-12);
verifyEqual(t,tm.coordinates.reconstruct(r,1,2),r.xyz+2*u,'AbsTol',1e-12);
end

function testNormalization(t)
power = [4 8;1 2;0 0];
scaled = tm.loads.normalize(power,120);
verifyEqual(t,scaled,[40 80;10 20;0 0],'AbsTol',1e-12);
verifyEqual(t,tm.loads.normalize(power,0),zeros(size(power)));
end

function testMaterialsAndCache(t)
c = caseFixture(t);
provider = t.TestData.provider;
[c,result] = tm.simulation.runCase(c,provider);
verifyNotEqual(t,result{1}.u,result{2}.u);
provider.run = @(varargin) error('tm:UnexpectedExecution','Cache should be reused.');
[~,again] = tm.simulation.runCase(c,provider);
verifyEqual(t,result,again);
c.power(end,1) = c.power(end,1)+1;
[cached,~] = tm.simulation.cached(c,provider);
verifyEmpty(t,cached);
verifyError(t,@() tm.simulation.runCase(c,provider),'tm:UnexpectedExecution');
end

function testInterface(t)
c = caseFixture(t);
provider = t.TestData.provider;
g = tm.geometry.build(c.config);
r = provider.run(c.materials(1),c.time,c.power,c.config,[]);
tm.simulation.validateResult(r,c.time,g);
r.u(:,3,:) = [];
verifyTrue(t,throws(@() tm.simulation.validateResult(r,c.time,g)));
r = reference(t);
r.frame = "local";
r.rotation = zeros(3,3,numel(r.ids));
verifyTrue(t,throws(@() tm.simulation.validateResult(r,r.time,g)));
badTime = flipud(c.time);
verifyTrue(t,throws(@() tm.simulation.validateInputs(c.materials(1),badTime,c.power,c.config)));
end

function r = reference(t)
c = t.TestData.config;
p = t.TestData.provider;
r = p.run(c.materials(1),0,zeros(1,size(c.heaters,1)),c,[]);
end

function c = caseFixture(t)
c = tm.loads.newCase("Test heating",t.TestData.config);
c.power(:) = 30;
end

function didThrow = throws(f)
didThrow = false;
try
    f();
catch
    didThrow = true;
end
end

