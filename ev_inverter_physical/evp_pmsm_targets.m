function evp_pmsm_targets(blk)
%EVP_PMSM_TARGETS  Consistent initial conditions for the PMSM block.
%   Rotor speed = speed of the velocity source, stator currents = 0.
%   Without this the initial solve fails and starts with currents of >100 kA.
D = get_param(blk, 'DialogParameters');
if ~isstruct(D), D = get_param(blk, 'ObjectParameters'); end
f = fieldnames(D);
vars = regexprep(f(~cellfun(@isempty, regexp(f, '_specify$'))), '_specify$', '');
fprintf('PMSM initial-target variables: %s\n', strjoin(vars(:).', ', '));
gotSpeed = false;
for k = 1:numel(vars)
    n = vars{k};
    % '..._nominal' entries are scaling values, not initial targets
    if ~any(strcmp(f, n)) || ~isempty(regexp(n, '_nominal$', 'once')), continue, end
    if ~isempty(strfind(n, 'angular_velocity'))
        target(n, 'evp_wm', 'rad/s');  gotSpeed = true;
    elseif ~isempty(regexp(n, '^i_', 'once')) || ~isempty(strfind(n, 'current'))
        target(n, '0', 'A');
    end
end
if ~gotSpeed
    fprintf('All PMSM parameters:\n');  fprintf('  %s\n', f{:});
    error('evp_pmsm_targets: rotor speed target not found (list printed above).');
end
    function target(n, value, unit)
        set_param(blk, [n '_specify'], 'on');
        if any(strcmp(f, [n '_unit'])), set_param(blk, [n '_unit'], unit); end
        set_param(blk, n, value);
        set_param(blk, [n '_priority'], 'High');
        fprintf('  set %s = %s %s\n', n, value, unit);
    end
end
