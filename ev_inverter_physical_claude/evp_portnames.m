function [names, labels] = evp_portnames(blk)
%EVP_PORTNAMES  Names and labels of the physical ports of a block.
P = simscape.connectionPortProperties(blk);
names = cell(1, numel(P));  labels = names;
for k = 1:numel(P)
    names{k} = char(P(k).Name);
    s = string(P(k).Label);
    if ismissing(s), labels{k} = ''; else, labels{k} = char(s); end
end
end
