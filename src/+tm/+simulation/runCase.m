function [c,results] = runCase(c,provider)
key = struct('config',c.config,'time',c.time,'power',c.power,'initial',c.initial, ...
    'provider',string(provider.id));
assert(~isempty(c.materials) && all(ismember(string(c.materials),string(c.config.materials))), ...
    'Select valid materials for the case.');
if isempty(c.cache) || ~isequaln(c.cache.key,key)
    c.cache = struct('key',key,'materials',strings(1,0),'results',{{}});
end
results = cell(numel(c.materials),1);
for j = 1:numel(c.materials)
    material = c.materials(j);
    g = tm.simulation.validateInputs(material,c.time,c.power,c.config);
    index = find(c.cache.materials==material,1);
    if isempty(index)
        r = provider.run(material,c.time,c.power,c.config,c.initial);
        tm.simulation.validateResult(r,c.time,g);
        c.cache.materials(end+1) = material;
        c.cache.results{end+1} = r;
    else
        r = c.cache.results{index};
        tm.simulation.validateResult(r,c.time,g);
    end
    results{j} = r;
end
end
