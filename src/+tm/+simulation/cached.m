function [results,names] = cached(c,provider)
results = {};
names = strings(1,0);
key = struct('config',c.config,'time',c.time,'power',c.power,'initial',c.initial, ...
    'provider',string(provider.id));
if isempty(c.cache) || ~isequaln(c.cache.key,key)
    return
end
[found,index] = ismember(c.materials,c.cache.materials);
results = c.cache.results(index(found));
names = c.materials(found);
end
