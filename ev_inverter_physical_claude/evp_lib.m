function p = evp_lib(path)
%EVP_LIB  Library block path, tolerant of line breaks inside block names.
try
    get_param(path, 'Handle');  p = path;  return
catch
end
parts = strsplit(path, '/');
root = parts{1};  want = strtrim(regexprep(parts{end}, '\s+', ' '));
all = find_system(root, 'LookUnderMasks','all', 'FollowLinks','on', 'Type','Block');
for k = 1:numel(all)
    n = strtrim(regexprep(get_param(all{k}, 'Name'), '\s+', ' '));
    if strcmp(n, want), p = all{k}; return, end
end
error('evp_lib: block "%s" not found in library %s.', want, root);
end
