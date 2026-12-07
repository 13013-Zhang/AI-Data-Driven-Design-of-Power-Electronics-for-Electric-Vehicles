function name = evp_port(blk, want)
%EVP_PORT  Resolve a port by name, then label; single-port blocks need no match.
[names, labels] = evp_portnames(blk);
k = find(strcmp(names, want), 1);
if isempty(k), k = find(strcmp(labels, want), 1); end
if isempty(k), k = find(strcmpi(names, want), 1); end
if isempty(k) && numel(names) == 1, k = 1; end
if isempty(k)
    list = strjoin(strcat(names, ' (label "', labels, '")'), ', ');
    error('evp_port: no port "%s" on %s.\nAvailable ports: %s', want, blk, list);
end
name = names{k};
end
