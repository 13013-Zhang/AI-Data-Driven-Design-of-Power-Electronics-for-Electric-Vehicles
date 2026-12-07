function evp_set(blk, candidates, prompt, value, unit)
%EVP_SET  Set a Simscape parameter found by code name or by dialog prompt.
D = get_param(blk, 'DialogParameters');
if ~isstruct(D), D = get_param(blk, 'ObjectParameters'); end
f = fieldnames(D);
hit = '';
for k = 1:numel(candidates)
    if any(strcmp(f, candidates{k})), hit = candidates{k}; break, end
end
if isempty(hit)
    for k = 1:numel(f)
        if isfield(D.(f{k}), 'Prompt') && strncmpi(D.(f{k}).Prompt, prompt, numel(prompt)) ...
                && isempty(strfind(lower(D.(f{k}).Prompt), 'parameterization'))
            hit = f{k};  break
        end
    end
end
if isempty(hit)
    fprintf('Parameters of %s:\n', blk);
    for k = 1:numel(f)
        if isfield(D.(f{k}), 'Prompt'), q = D.(f{k}).Prompt; else, q = ''; end
        fprintf('  %-32s %s\n', f{k}, q);
    end
    error('evp_set: cannot find parameter "%s" (list printed above).', prompt);
end
if ~isempty(unit) && any(strcmp(f, [hit '_unit']))
    set_param(blk, [hit '_unit'], unit);
end
set_param(blk, hit, value);
end
