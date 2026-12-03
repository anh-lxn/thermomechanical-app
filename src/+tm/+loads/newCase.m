function c = newCase(name,config)
[~,id] = fileparts(tempname);
t = (0:5:100).';
c = struct('id',string(id),'name',string(name),'description',"",'config',config, ...
    'time',t,'power',zeros(numel(t),size(config.heaters,1)), ...
    'materials',string(config.materials),'initial',[],'cache',[]);
end
